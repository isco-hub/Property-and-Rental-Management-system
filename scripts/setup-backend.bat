@echo off
echo Setting up NyumbaHub Backend...

echo.
echo 1. Starting PostgreSQL and Redis with Docker...
cd ..\docker
docker-compose up -d

echo.
echo 2. Installing Python dependencies...
cd ..\backend
pip install -r requirements.txt

echo.
echo 3. Running database migrations...
python manage.py makemigrations
python manage.py migrate

echo.
echo 4. Creating superuser (follow prompts)...
python manage.py createsuperuser

echo.
echo 5. Starting Django development server...
python manage.py runserver

pause