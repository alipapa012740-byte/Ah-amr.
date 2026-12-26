FROM python:3.12-slim
WORKDIR /srv/ah-ai
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app ./app
ENV AH_DATABASE_PATH=/srv/ah-ai/data/ah_ai.db
EXPOSE 8000
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
