# Dockerfile pour n8n avec optimisations AWS
FROM n8nio/n8n:latest

# Installer les dépendances nécessaires pour n8n et AWS
RUN apk add --no-cache \
    curl \
    wget \
    python3 \
    py3-pip \
    git \
    openssh-client \
    && rm -rf /var/cache/apk/*

# Installer AWS CLI et outils Python populaires pour n8n
RUN pip3 install \
    awscli \
    boto3 \
    requests \
    python-dateutil \
    pytz

# Installer Node.js modules supplémentaires couramment utilisés avec n8n
USER root
RUN npm install -g \
    axios \
    mysql2 \
    pg \
    nodemailer \
    moment \
    lodash

# Créer un utilisateur pour n8n (plus sécurisé)
RUN addgroup -g 1000 n8n && \
    adduser -u 1000 -G n8n -s /bin/sh -D n8n

# Configurer l'environnement
ENV N8N_USER_FOLDER="/home/n8n/.n8n"
ENV N8N_LOG_LEVEL="info"
ENV N8N_LOG_OUTPUT="console"
ENV NODE_ENV="production"

# Créer les répertoires nécessaires
RUN mkdir -p /home/n8n/.n8n && \
    chown -R n8n:n8n /home/n8n

# Exposer le port n8n
EXPOSE 5678

# Passer à l'utilisateur n8n
USER n8n

# Point d'entrée par défaut
CMD ["n8n", "start"]
