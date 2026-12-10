from django import template
from django.core.cache import cache
from django.db.models import Count
from django.utils import timezone
from datetime import timedelta
from questions.models import Tag, User, Question, Answer
from django.db.models import F, Q

register = template.Library()


@register.inclusion_tag('questions/templatetags/popular_tags.html')
def popular_tags():
    cache_key = 'popular_tags'
    tags = cache.get(cache_key)

    if tags is None:
        three_months_ago = timezone.now() - timedelta(days=90)
        tags = list(Tag.objects.filter(
            questions__created_at__gte=three_months_ago
        ).annotate(
            count=Count('questions')
        ).order_by('-count')[:10].values('id', 'name', 'count'))

        cache.set(cache_key, tags, timeout=60*30)

    return {'tags': tags}


@register.inclusion_tag('questions/templatetags/best_members.html')
def best_members():
    cache_key = 'best_members'
    members = cache.get(cache_key)

    if members is None:
        one_week_ago = timezone.now() - timedelta(days=7)

        from django.db.models import Count as Count_
        members_list = []

        users = User.objects.filter(
            Q(questions__created_at__gte=one_week_ago) |
            Q(answers__created_at__gte=one_week_ago)
        ).distinct()

        for user in users:
            question_rating = sum(
                q.rating for q in user.questions.filter(created_at__gte=one_week_ago)
            )
            answer_rating = sum(
                a.rating for a in user.answers.filter(created_at__gte=one_week_ago)
            )
            total_rating = question_rating + answer_rating

            members_list.append({
                'id': user.id,
                'username': user.username,
                'rating': total_rating
            })

        members = sorted(members_list, key=lambda x: x['rating'], reverse=True)[:10]
        cache.set(cache_key, members, timeout=60*30)

    return {'members': members}
