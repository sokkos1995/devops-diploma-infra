# Диплом. Облако и Managed Kubernetes

Развёртывание пунктов 1 и 2 диплома: сервисный аккаунт и бакет для state, VPC в трёх зонах, региональный мастер Yandex Managed Kubernetes и прерываемая группа узлов. Ansible не ставит кластер, а проверяет его с локальной машины.

## Структура

```
diploma-infra/
├── terraform/
│   ├── bootstrap/   # бакет state. Аккаунт создан один раз, state локальный
│   └── infra/       # VPC, IAM кластера, KMS, мастер, node group. State в бакете
└── ansible/         # playbook: kubeconfig и kubectl get
```

Нужны: Terraform `~> 1.15`, `yc`, `kubectl`, Ansible и публичный ключ `~/.ssh/id_ed25519.pub`.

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

Региональный мастер в `ru-central1-a`, `ru-central1-d` и `ru-central1-e`. Сеть кластера в режиме Cilium tunnel, чтобы не занимать дополнительные подсети под pods и services. Группа узлов прерываемая: 2 vCPU 20%, 4 ГБ, HDD 32 ГБ, одна нода в `ru-central1-d`. В `a` квота на 32 ГБ ещё не проходит, в `e` доступно 20 ГБ, а API ноды требует минимум 30 ГБ. Размер группы — переменная `node_count`.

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

## Уничтожение стенда

Сначала кластер, потом бакет. `backend.hcl` нужен, пока удаляется инфраструктура. Аккаунт `sokkos-netology` и `~/.authorized_key.json` Terraform не удаляет: они заведены один раз и остаются в профиле shell.

```bash
cd terraform/infra
terraform destroy

cd ../bootstrap
terraform destroy
```
