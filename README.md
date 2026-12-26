# MLOps Interface

Gradio отправляет английский отзыв в ClearML Serving и показывает тональность.
Для ответа `{"y":[1]}` приложение выводит «Негативный отзыв», для `{"y":[2]}` — «Позитивный отзыв».

## Запуск на ноутбуке

Из корня проекта на Linux x86-64 выполни

```bash
cp -n .env.example .env
pixi install --locked
pixi run start
```

Открой http://127.0.0.1:7860. Переменная `MODEL_API_URL` в файле `.env` задаёт адрес модели.
Для предсказаний требуется доступ к API с твоего IP. Запусти `pixi run check` для проверки
Ruff, форматирования и тестов. Тесты подменяют ответы HTTP и работают без VPS.

## Локальный Docker

```bash
cp -n .env.example .env
docker build -t mlops-interface:local .
docker run --rm --name mlops-interface-local --env-file .env -p 127.0.0.1:8501:8501 mlops-interface:local
```

Открой http://127.0.0.1:8501. Для остановки нажми Ctrl+C.

## Первый деплой

До первого push в main создай репозиторий `mlops-interface` на Docker Hub и подготовь VPS.
На сервере нужны Docker Engine, curl, SSH и свободный порт 8501.
Пользователь деплоя должен иметь доступ к Docker без запроса пароля sudo.
Для приватного образа заранее выполни `docker login` на VPS
под этим пользователем с отдельным токеном чтения.

В GitHub открой **Settings → Secrets and variables → Actions → New repository secret**.
Создай шесть секретов репозитория.

| Имя | Значение |
|---|---|
| DOCKER_USERNAME | Имя пользователя Docker Hub, которому принадлежит репозиторий |
| DOCKER_PASSWORD | Токен Docker Hub с правами чтения и записи |
| HOST | IP или DNS-имя VPS без протокола |
| USER | Пользователь SSH на VPS |
| SSH_KEY | Приватный ключ деплоя в формате OpenSSH. Парный публичный ключ должен быть в authorized_keys |
| SSH_FINGERPRINT | Проверенный SHA256-отпечаток ключа хоста SSH, включая префикс SHA256: |

Отпечаток ключа сервера можно посмотреть через доверенную консоль VPS

```bash
ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
```

Используй второе поле вывода для сервера с ключом Ed25519. Деплой рассчитан на SSH
по порту 22 и отдельный ключ без парольной фразы. Не добавляй приватные ключи или .env в Git.

## GitHub Actions

[main.yml](.github/workflows/main.yml) проверяет pull request в main без публикации.
Push в main или ручной запуск на main выполняет три задания по порядку.

1. `tests` запускает Ruff и pytest, проверяет синтаксис скрипта деплоя.
2. `build_and_push_to_docker_hub` отправляет образ с тегами latest и SHA коммита.
3. `deploy` выполняет [scripts/deploy.sh](scripts/deploy.sh) по SSH. Скрипт скачивает
   образ по SHA, сохраняет предыдущий контейнер и запускает новый на том же порту.
   При замене будет короткий перерыв. Если проверка готовности или GET /config
   не проходит, скрипт пытается вернуть предыдущий контейнер и сообщает о сбое.

Nginx проксирует https://clearmlapp.duckdns.org на 127.0.0.1:8501.
По умолчанию приложение использует https://clearmlpredict.duckdns.org/serve/sentiment_analyze/1.
Для смены адреса задай переменную репозитория `MODEL_API_URL` в GitHub Actions
и повтори деплой. Локальный файл .env остаётся на ноутбуке.
Проверь предсказание на реальном отзыве после запуска.

## Ручной откат

Если нужно вернуть ранее опубликованный образ, укажи его полный SHA и выполни
из корня локального проекта, подставив свои имя Docker Hub и адрес SSH

```bash
ssh user@host 'IMAGE=woody1502/mlops-interface:REPLACE_WITH_COMMIT_SHA sh -s' < scripts/deploy.sh
```

При использовании другого API передай также MODEL_API_URL в удалённой команде.
