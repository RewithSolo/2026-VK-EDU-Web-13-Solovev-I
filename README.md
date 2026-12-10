# Сайт с вопросами по BlueLock
Соловьев Иван Web-13
`Я использовал для тестирования google chrome и dia, а safari немного грустит у меня почему-то от bootstrap.`

```bash
# Поднять django app сервер
docker-compose up -d
docker-compose exec -T web python manage.py migrate
docker-compose exec -T web python manage.py fill_db 5
```

## Домашнее задание 5:
1. Добавил websocket real-time обновлений (centrifugo)
2. Добавил фоновые и периодические задач (celery + celerybeat)
3. Добавил механизма кеширования
4. Добавил email-уведомления
5. Реализовал функцию полнотекстового поиска.






