# Общие настройки репозиториев kettarry

![Общие настройки репозиториев kettarry](docs/media/banner.svg)

[![CI](https://img.shields.io/github/actions/workflow/status/kettarry/.github/ci.yml?branch=main&label=CI&style=flat)](https://github.com/kettarry/.github/actions/workflows/ci.yml?query=branch%3Amain)

[English](README.md) · **Русский** | [Создать репозиторий](#создание-репозитория) · [Защита ветки](#защита-main) · [CI](#ci) · [Шаблон](https://github.com/kettarry/repository-template)

Политика безопасности и шаблоны issues и pull requests доступны всем репозиториям владельца, у которых нет своего файла соответствующего типа. Чтобы изменить инструкцию для отдельного проекта, добавьте локальный файл в его репозиторий.

В публичных проектах пишите документацию, Issues, PR, сообщения коммитов и заметки к релизам на английском. Для русского перевода используйте `README.ru.md` и свяжите обе версии ссылками.

## Создание репозитория

**Команда создаёт публичный репозиторий.** Для нового проекта понадобятся GitHub CLI, jq и учётная запись с правом создавать и администрировать репозитории `kettarry`. Выполните в терминале, подставив имя проекта вместо `my-project`:

```sh
gh repo clone kettarry/.github kettarry-defaults
cd kettarry-defaults
./scripts/new-repo --public my-project
```

Команда создаёт **публичный** репозиторий из [repository-template](https://github.com/kettarry/repository-template), применяет защиту `main`, включает Dependabot alerts и security updates, приватные сообщения об уязвимостях, secret scanning с push protection и CodeQL default setup. GitHub автоматически удаляет исходную ветку проекта после слияния PR, если правила защиты разрешают её удаление. Результаты первого анализа CodeQL появляются в **Security → Code scanning** после выполнения GitHub Actions.

После прерывания выполните `./scripts/new-repo --resume my-project`. Режим продолжения проверяет происхождение репозитория перед настройкой. Он также подходит для публичного репозитория, созданного кнопкой **Use this template** из того же шаблона.

Для приватного проекта можно скопировать файлы кнопкой **Use this template** и выбрать **Private**. Доступность защиты ветки и функций анализа зависит от плана и типа владельца. [Возможности CodeQL](https://docs.github.com/en/code-security/code-scanning/enabling-code-scanning/configuring-default-setup-for-code-scanning) · [Доступность rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets)

## Защита main

Общие правила хранятся в [main-ruleset.json](scripts/main-ruleset.json). Изменения проходят через pull request. Перед слиянием ветка должна быть актуальна, обсуждения закрыты, обязательные проверки GitHub Actions успешны. Удаление `main` и force push запрещены. Владелец может слить свой PR без второго участника. Список обхода пуст.

[Отдельное правило](scripts/owner-merge.json) разрешает обновлять `main` только `@kettarry` через PR. Обязательные проверки CI действуют и для владельца. В шаблоне `.github/CODEOWNERS` назначает `@kettarry` владельцем всех файлов. `new-repo` проверяет этот файл, [оставляет только squash, включает удаление веток после слияния и отключает автослияние](scripts/merge-settings.json). Оба режима останавливаются, если остался `merge-shared-ci.yml`. Удалите его через PR перед повторным запуском.

У новых проектов обязательная проверка называется `CI gate`. У `phonoteka` ту же роль выполняют три существующие проверки — `Go`, `Git history` и `Go vulnerabilities`.

GitHub применяет ruleset отдельно в каждом репозитории личного аккаунта. Для публичного проекта используйте `./scripts/sync-main ИМЯ` из этой рабочей копии. **Скрипт может создать правило.** При расхождении скрипт покажет ссылку на правило. После сверки примените общую версию командой `./scripts/sync-main --update ID ИМЯ` для каждого нужного репозитория. Создание пустого проекта через обычную кнопку **New repository** пропускает настройку CI и ruleset.

## CI

В шаблоне workflow проверяет pull requests и изменения в `main` на Linux. Он вызывает общую [проверку CI](actions/ci/action.yml), закреплённую по SHA коммита. Она проверяет синтаксис workflows с actionlint, сканирует историю Git с Gitleaks и запускает `make ci`. Добавьте сборку и тесты проекта в эту цель. Dependabot предлагает обновления ссылок на GitHub Actions в отдельных PR. Для этих PR действуют те же правила: их сливает владелец через squash.