@echo off
echo Starting Celery Worker...
cd ..\backend
celery -A nyumbahub worker --loglevel=info --pool=solo