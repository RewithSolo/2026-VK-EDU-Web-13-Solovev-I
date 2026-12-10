from celery import shared_task
from django.core.cache import cache
from django.core.mail import send_mail
from django.utils import timezone
from django.conf import settings
from datetime import timedelta
from django.db.models import Count, Q, F
import requests
from .models import Question, Tag, Answer, User


POPULAR_TAGS_CACHE_KEY = 'popular_tags'
BEST_MEMBERS_CACHE_KEY = 'best_members'


@shared_task
def update_popular_tags_cache():
    three_months_ago = timezone.now() - timedelta(days=90)
    popular_tags = Tag.objects.filter(
        questions__created_at__gte=three_months_ago
    ).annotate(
        count=Count('questions')
    ).order_by('-count')[:10]

    tags_data = [
        {'id': tag.id, 'name': tag.name, 'count': tag.count}
        for tag in popular_tags
    ]
    cache.set(POPULAR_TAGS_CACHE_KEY, tags_data, timeout=60*30)
    return tags_data


@shared_task
def update_best_members_cache():
    one_week_ago = timezone.now() - timedelta(days=7)

    best_members = User.objects.annotate(
        total_rating=F('questions__rating') + F('answers__rating')
    ).filter(
        Q(questions__created_at__gte=one_week_ago) |
        Q(answers__created_at__gte=one_week_ago)
    ).distinct().order_by('-total_rating')[:10]

    members_data = []
    for user in best_members:
        question_rating = sum(q.rating for q in user.questions.filter(created_at__gte=one_week_ago))
        answer_rating = sum(a.rating for a in user.answers.filter(created_at__gte=one_week_ago))
        total_rating = question_rating + answer_rating

        members_data.append({
            'id': user.id,
            'username': user.username,
            'rating': total_rating
        })

    cache.set(BEST_MEMBERS_CACHE_KEY, members_data, timeout=60*30)
    return members_data


@shared_task
def send_new_answer_notification(question_id, answer_id):
    try:
        question = Question.objects.get(id=question_id)
        answer = Answer.objects.get(id=answer_id)

        subject = f'Новый ответ на вопрос: {question.title}'
        message = f'''
        На ваш вопрос "{question.title}" дан новый ответ:

        {answer.text}

        Ответ от: {answer.author.username}

        Перейти к вопросу: http://localhost:8000/questions/{question.id}/
        '''

        send_mail(
            subject,
            message,
            settings.DEFAULT_FROM_EMAIL,
            [question.author.email],
            fail_silently=False,
        )
    except Exception as e:
        print(f"Error sending email: {e}")


@shared_task
def notify_centrifugo_new_answer(question_id, answer_id):
    try:
        answer = Answer.objects.get(id=answer_id)
        channel = f'question_{question_id}'

        data = {
            'answer_id': answer_id,
            'author': answer.author.username,
            'text': answer.text,
            'created_at': answer.created_at.isoformat(),
            'rating': answer.rating,
        }

        headers = {
            'Content-Type': 'application/json',
            'Authorization': f'apikey {settings.CENTRIFUGO_API_KEY}'
        }

        payload = {
            'method': 'publish',
            'params': {
                'channel': channel,
                'data': data,
            }
        }

        api_url = settings.CENTRIFUGO_API_URL
        if not api_url.endswith('/'):
            api_url += '/'

        response = requests.post(
            api_url,
            json=payload,
            headers=headers,
            timeout=5
        )
        response.raise_for_status()
        return {'success': True}
    except Exception as e:
        print(f"Error notifying Centrifugo: {e}")
        return {'success': False, 'error': str(e)}
