# Диплом. Облако и Managed Kubernetes

Развёртывание пунктов 1 и 2 диплома: сервисный аккаунт и бакет для state, VPC в трёх зонах, региональный мастер Yandex Managed Kubernetes и прерываемая группа узлов. Ansible не ставит кластер, а проверяет его с локальной машины.

## Структура

```
diploma-infra/
├── terraform/
│   ├── bootstrap/   # бакет state. Аккаунт создан один раз, state локальный
│   └── infra/       # VPC, IAM, KMS, реестр, мастер, node group. State в бакете
├── k8s/             # ingress-nginx и kube-prometheus-stack
├── ansible/         # playbook: kubeconfig и kubectl get
└── .github/workflows/terraform.yml
```

Нужны: Terraform `~> 1.15`, `yc`, `kubectl`, Helm, Ansible. Публичный ключ нод лежит в `terraform/infra/ssh-public-key.pub`, приватная половина остаётся в `~/.ssh/id_ed25519`.

Каталог `b1g51e8snmd071om17j0`, папка `b1gkfhvrdn8er82j6v3s`. Другой каталог задаётся переменными `cloud_id` и `folder_id`.

Сервисный аккаунт `sokkos-netology` с ролью `editor` на папку создаётся один раз. Это не `admin`: аккаунт управляет ресурсами, но не назначает роли. Authorized key лежит в `~/.authorized_key.json`. Тот же аккаунт используется Terraform, мастером и нодами. Имя меняется переменными `sa_name` и `k8s_sa_name`.

Если `terraform` падает с `dns: A record lookup error`, запустите команду с `GODEBUG=netdns=go`.

## 1. Backend (Terraform)

Аккаунт и ключ создаются один раз, не перед каждым `apply`. Роль `editor` тоже назначается один раз: сам аккаунт выдать её себе не может. Если `sokkos-netology` и `~/.authorized_key.json` уже есть, команды ниже пропускаются.

```bash
yc iam service-account create --name sokkos-netology --folder-id b1gkfhvrdn8er82j6v3s
yc resource-manager folder add-access-binding --id b1gkfhvrdn8er82j6v3s \
  --role editor --service-account-name sokkos-netology
yc iam key create --service-account-name sokkos-netology \
  --folder-id b1gkfhvrdn8er82j6v3s --output ~/.authorized_key.json
chmod 600 ~/.authorized_key.json
```

В `~/.zshrc` и `~/.bashrc`:

```bash
export YC_SERVICE_ACCOUNT_KEY_FILE="$HOME/.authorized_key.json"
```

Провайдеры `bootstrap` и `infra` читают этот файл (`sa_key_file`, по умолчанию `~/.authorized_key.json`). `YC_TOKEN` не нужен.

Дальше bootstrap создаёт бакет state и статический ключ бакета:

```bash
cd terraform/bootstrap
terraform init
terraform apply
```

После apply:

- `terraform/infra/backend.hcl` — бакет и ключи backend (в git не попадает)
- в output будут `bucket`, `service_account_id` и путь к `backend.hcl`

## 2. Сеть и кластер (Terraform)

Региональный мастер в `ru-central1-a`, `ru-central1-d` и `ru-central1-e`. Сеть кластера в режиме Cilium tunnel, чтобы не занимать дополнительные подсети под pods и services. Группа узлов прерываемая: 4 vCPU 50%, 8 ГБ, HDD 32 ГБ, одна нода в `ru-central1-d`. Квота ядер зоны не пускает вторую машину рядом со старой, поэтому смена размера идёт без расширения группы (`max_expansion = 0`): Яндекс останавливает текущую ноду и меняет её на месте. В `a` квота на диск 32 ГБ не проходит, в `e` доступно 20 ГБ, а API ноды требует минимум 30 ГБ, поэтому воркеры стоят только в `d`. Размер группы — переменная `node_count`.

Тот же apply создаёт KMS-ключ `k8s-diploma` и Container Registry `diploma`. Если ключ уже был в облаке до этого ресурса, его нужно импортировать в state до apply, иначе появится второй ключ и мастер сменит шифрование:

```bash
cd terraform/infra
terraform init -backend-config=backend.hcl
terraform import yandex_kms_symmetric_key.k8s "$(yc kms symmetric-key get --name k8s-diploma --format json | jq -r .id)"
terraform apply
```

После apply в output есть `registry_id`. Образ приложения: `cr.yandex/<registry_id>/home`. Роль `editor` у `sokkos-netology` уже позволяет и push из CI, и pull с нод.

Кластер создаётся примерно 10–20 минут.

```bash
cd ../infra
terraform init -backend-config=backend.hcl
terraform apply
```

Больше нод:

```bash
terraform apply -var='node_count=3'
```

После apply в output:

- `master_public_ip` — публичный адрес API
- `kubeconfig_command` — команда, которая записывает доступ в `~/.kube/config`
- `ingress_public_ip` — статический IP для ingress-nginx
- `app_fqdn` — `netology-diploma-sokkos.ru`
- `dns_zone_ns` — NS зоны Cloud DNS

## 3. Проверка кластера (Ansible)

Плейбук ждёт статус `RUNNING`, записывает kubeconfig и выполняет `kubectl get nodes` и `kubectl get pods --all-namespaces`.

```bash
cd ../../ansible
ansible-playbook playbook.yml
```

Проверка вручную:

```bash
kubectl get nodes
kubectl get pods --all-namespaces
```

## 4. Ingress и мониторинг

Один балансировщик ingress-nginx слушает 80 порт на статическом IP из Terraform (`yandex_vpc_address.ingress`). A-запись Cloud DNS `netology-diploma-sokkos.ru` указывает на этот IP. Приложение: `http://netology-diploma-sokkos.ru/`, Grafana: `http://netology-diploma-sokkos.ru/grafana`. Prometheus и Alertmanager снаружи не публикуются.

Чарт `kube-prometheus-stack` 94.5.0 ставит оператор, Prometheus, Grafana, Alertmanager и node-exporter. Дашборды Kubernetes приходят вместе с чартом. Values лежат в `k8s/monitoring-values.yaml`: retention Prometheus 12 часов, том 5 ГБ класса `yc-network-hdd`.

После `terraform apply` в `terraform/infra`:

```bash
cd k8s
INGRESS_IP="$(cd ../terraform/infra && terraform output -raw ingress_public_ip)" \
  ./install-cluster.sh
```

Скрипт сам подставляет `loadBalancerIP` и FQDN Grafana, если outputs уже есть.

Grafana: логин `admin`, пароль `diploma-admin`.

Текущий стенд: приложение `http://netology-diploma-sokkos.ru/`, Grafana `http://netology-diploma-sokkos.ru/grafana`. Проверка DNS: `dig @ns1.yandexcloud.net netology-diploma-sokkos.ru A`.

## 5. Terraform из GitHub Actions

Workflow `.github/workflows/terraform.yml` на pull request делает `terraform plan`, на push в `main` ещё и `terraform apply`. `destroy` в workflow нет.

Секреты репозитория `sokkos1995/devops-diploma-infra` (и те же три в репозитории приложения, ему для сборки нужен только ключ SA):

| Секрет | Откуда |
| --- | --- |
| `YC_SA_JSON` | содержимое `~/.authorized_key.json` |
| `TF_STATE_ACCESS_KEY` | `access_key` из `terraform/infra/backend.hcl` |
| `TF_STATE_SECRET_KEY` | `secret_key` из того же файла |

Бакет state в workflow указан явно: `diploma-tfstate-b1gkfhvrdn8er82j6v3s`. `backend.hcl` в git не коммитится.

Для сдачи подойдут скриншоты зелёного apply на вкладке Actions.

## Уничтожение стенда

Сначала кластер, потом бакет. `backend.hcl` нужен, пока удаляется инфраструктура. Аккаунт `sokkos-netology` и `~/.authorized_key.json` Terraform не удаляет: они заведены один раз и остаются в профиле shell.

```bash
cd terraform/infra
terraform destroy

cd ../bootstrap
terraform destroy
```
