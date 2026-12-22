FROM python:3.11-slim AS builder
WORKDIR /build
COPY requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

FROM python:3.11-slim
WORKDIR /app
RUN apt-get update && apt-get upgrade -y && rm -rf /var/lib/apt/lists/* \
    && useradd --create-home --shell /usr/sbin/nologin appuser
COPY --from=builder /install /usr/local
RUN pip install --no-cache-dir --upgrade "pip>=25.0" "setuptools>=78.1.1" "wheel>=0.46.2" "jaraco.context>=6.1.0" \
    && rm -rf /usr/local/lib/python3.11/ensurepip/_bundled/setuptools-70.* \
              /usr/local/lib/python3.11/ensurepip/_bundled/setuptools-*.whl \
              /usr/local/lib/python3.11/site-packages/setuptools/_vendor/wheel-0.45.* \
              /usr/local/lib/python3.11/site-packages/setuptools/_vendor/jaraco.context-5.* \
              /usr/local/lib/python3.11/site-packages/setuptools-70.* \
              /usr/local/lib/python3.11/site-packages/wheel-0.45.* \
              /usr/local/lib/python3.11/site-packages/jaraco.context-5.*
COPY app.py .
USER appuser
EXPOSE 5000
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:5000/health')" || exit 1
CMD ["gunicorn", "-b", "0.0.0.0:5000", "app:app"]
