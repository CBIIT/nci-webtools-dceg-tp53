FROM public.ecr.aws/amazonlinux/amazonlinux:2023

RUN dnf -y update && \
    dnf -y install \
    python3.13 \
    python3.13-pip \
    shadow-utils \
    && dnf clean all

RUN useradd --uid 1001 --user-group --no-create-home --shell /sbin/nologin app

WORKDIR /app

COPY requirements.txt .

RUN python3.13 -m pip install --no-cache-dir -r requirements.txt

# remove python 3.9
RUN dnf -y --setopt=protected_packages= --setopt=clean_requirements_on_remove=False remove python3

COPY . /app

ENV PYTHONUNBUFFERED=1

ENV TZ=America/New_York

ENV PORT=8080

USER app

HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
    CMD python3.13 -c "import http.client, os, sys; c = http.client.HTTPConnection('127.0.0.1', int(os.environ.get('PORT', '8080')), timeout=4); c.request('GET', '/_ah/warmup'); sys.exit(0 if c.getresponse().status < 500 else 1)"

# exec replaces the shell so gunicorn receives SIGTERM directly for clean shutdown
CMD exec python3.13 -m gunicorn -t 120 -b :$PORT main:app
