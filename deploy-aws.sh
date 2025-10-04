#!/bin/bash

# Script de déploiement AWS pour n8n
# Auteur: Assistant IA
# Usage: ./deploy-aws.sh [environment]

set -e

ENVIRONMENT=${1:-production}
PROJECT_NAME="n8n-automation"
REGION=${AWS_REGION:-eu-west-3}

echo "🚀 Déploiement de n8n sur AWS - Environnement: $ENVIRONMENT"
echo "=================================================="

# Fonction pour vérifier les prérequis
check_prerequisites() {
    echo "📋 Vérification des prérequis..."
    
    # Vérifier AWS CLI
    if ! command -v aws &> /dev/null; then
        echo "❌ AWS CLI n'est pas installé. Installez-le :"
        echo "curl 'https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip' -o 'awscliv2.zip'"
        echo "unzip awscliv2.zip"
        echo "sudo ./aws/install"
        exit 1
    fi
    
    # Vérifier Docker
    if ! command -v docker &> /dev/null; then
        echo "❌ Docker n'est pas installé. Installez-le d'abord."
        exit 1
    fi
    
    # Vérifier Docker Compose
    if ! command -v docker-compose &> /dev/null; then
        echo "❌ Docker Compose n'est pas installé."
        exit 1
    fi
    
    # Vérifier la configuration AWS
    if ! aws sts get-caller-identity &> /dev/null; then
        echo "❌ AWS CLI n'est pas configuré. Exécutez: aws configure"
        exit 1
    fi
    
    echo "✅ Tous les prérequis sont satisfaits"
}

# Fonction pour créer les ressources AWS
create_aws_resources() {
    echo "🏗️  Création des ressources AWS..."
    
    # Créer un VPC s'il n'existe pas
    echo "Creating VPC..."
    VPC_ID=$(aws ec2 create-vpc \
        --cidr-block 10.0.0.0/16 \
        --tag-specifications "ResourceType=vpc,Tags=[{Key=Name,Value=n8n-vpc},{Key=Environment,Value=$ENVIRONMENT}]" \
        --query 'Vpc.VpcId' \
        --output text 2>/dev/null || aws ec2 describe-vpcs \
        --filters "Name=tag:Name,Values=n8n-vpc" \
        --query 'Vpcs[0].VpcId' \
        --output text)
    
    echo "VPC ID: $VPC_ID"
    
    # Créer des subnets
    echo "Creating subnets..."
    SUBNET_PUBLIC=$(aws ec2 create-subnet \
        --vpc-id $VPC_ID \
        --cidr-block 10.0.1.0/24 \
        --availability-zone ${REGION}a \
        --tag-specifications "ResourceType=subnet,Tags=[{Key=Name,Value=n8n-public-subnet}]" \
        --query 'Subnet.SubnetId' \
        --output text 2>/dev/null || aws ec2 describe-subnets \
        --filters "Name=tag:Name,Values=n8n-public-subnet" \
        --query 'Subnets[0].SubnetId' \
        --output text)
    
    SUBNET_PRIVATE=$(aws ec2 create-subnet \
        --vpc-id $VPC_ID \
        --cidr-block 10.0.2.0/24 \
        --availability-zone ${REGION}b \
        --tag-specifications "ResourceType=subnet,Tags=[{Key=Name,Value=n8n-private-subnet}]" \
        --query 'Subnet.SubnetId' \
        --output text 2>/dev/null || aws ec2 describe-subnets \
        --filters "Name=tag:Name,Values=n8n-private-subnet" \
        --query 'Subnets[0].SubnetId' \
        --output text)
    
    # Créer un Internet Gateway
    echo "Creating Internet Gateway..."
    IGW_ID=$(aws ec2 create-internet-gateway \
        --tag-specifications "ResourceType=internet-gateway,Tags=[{Key=Name,Value=n8n-igw}]" \
        --query 'InternetGateway.InternetGatewayId' \
        --output text 2>/dev/null || aws ec2 describe-internet-gateways \
        --filters "Name=tag:Name,Values=n8n-igw" \
        --query 'InternetGateways[0].InternetGatewayId' \
        --output text)
    
    aws ec2 attach-internet-gateway --vpc-id $VPC_ID --internet-gateway-id $IGW_ID 2>/dev/null || true
    
    echo "✅ Ressources réseau créées"
}

# Fonction pour déployer avec Docker Machine ou ECS
deploy_container() {
    echo "🐳 Déploiement du conteneur n8n..."
    
    # Option 1: Créer un EC2 et y déployer
    echo "Creating EC2 instance..."
    INSTANCE_ID=$(aws ec2 run-instances \
        --image-id ami-0c02fb55956c7d316 \
        --instance-type t3.medium \
        --key-name ${EC2_KEY_PAIR:-default} \
        --subnet-id $SUBNET_PUBLIC \
        --associate-public-ip-address \
        --user-data "#!/bin/bash
yum update -y
yum install -y docker git
service docker start
usermod -a -G docker ec2-user
curl -L \"https://github.com/docker/compose/releases/download/1.29.2/docker-compose-\$(uname -s)-\$(uname -m)\" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose" \
        --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=n8n-server},{Key=Environment,Value=$ENVIRONMENT}]" \
        --query 'Instances[0].InstanceId' \
        --output text)
    
    echo "Instance ID: $INSTANCE_ID"
    
    # Attendre que l'instance soit prête
    echo "⏳ Attente que l'instance soit prête..."
    aws ec2 wait instance-running --instance-ids $INSTANCE_ID
    
    # Récupérer l'IP publique
    PUBLIC_IP=$(aws ec2 describe-instances \
        --instance-ids $INSTANCE_ID \
        --query 'Reservations[0].Instances[0].PublicIpAddress' \
        --output text)
    
    echo "🌐 IP publique: $PUBLIC_IP"
    echo "📝 Connectez-vous à votre instance:"
    echo "ssh -i your-key.pem ec2-user@$PUBLIC_IP"
}

# Fonction pour créer des configurations de production
create_production_config() {
    echo "📝 Création de la configuration de production..."
    
    cat > docker-compose.prod.yml << EOF
version: '3.8'

services:
  # Base de données PostgreSQL sur RDS
  postgres:
    image: postgres:15-alpine
    container_name: n8n_postgres_backup
    restart: unless-stopped
    environment:
      POSTGRES_DB: ${POSTGRES_DB:-n8n_db}
      POSTGRES_USER: ${POSTGRES_USER:-n8n_user}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
      PGDATA: /var/lib/postgresql/data/pgdata
    volumes:
      - postgres_backup:/var/lib/postgresql/data
    networks:
      - n8n-network
    command: >
      bash -c "
      apt-get update && apt-get install -y postgresql-client
      PGPASSWORD=\$POSTGRES_PASSWORD pg_dump -h \$DB_HOST -U \$POSTGRES_USER \$POSTGRES_DB > backup.sql || echo 'RDS backup service'
      "

  n8n:
    build:
      context: .
      dockerfile: Dockerfile
    container_name: n8n_automation_server_prod
    restart: unless-stopped
    environment:
      DB_TYPE: postgresdb
      DB_POSTGRESDB_HOST: \${DB_HOST}
      DB_POSTGRESDB_PORT: 5432
      DB_POSTGRESDB_DATABASE: \${POSTGRES_DB}
      DB_POSTGRESDB_USER: \${POSTGRES_USER}
      DB_POSTGRESDB_PASSWORD: \${POSTGRES_PASSWORD}
      
      N8N_HOST: \${N8N_HOST}
      N8N_PORT: 5678
      N8N_PROTOCOL: https
      WEBHOOK_URL: https://\${DOMAIN_NAME}/webhook/
      
      N8N_SECURE_COOKIE: true
      N8N_JWT_SECRET: \${N8N_JWT_SECRET}
      
      N8N_LOG_LEVEL: info
      NODE_ENV: production
      
      GENERIC_TIMEZONE: Europe/Paris
      
    volumes:
      - n8n_data:/home/n8n/.n8n
    ports:
      - "5678:5678"
    networks:
      - n8n-network

volumes:
  postgres_backup:
    driver: local
  n8n_data:
    driver: local

networks:
  n8n-network:
    driver: bridge
EOF

    echo "✅ Configuration de production créée (docker-compose.prod.yml)"
}

# Fonction pour créer un fichier .env de production
create_production_env() {
    echo "🔐 Création du fichier .env de production..."
    
    # Générer des secrets sécurisés
    JWT_SECRET=$(openssl rand -base64 32)
    DB_PASSWORD=$(openssl rand -base64 16)
    REDIS_PASSWORD=$(openssl rand -base64 16)
    
    cat > .env.production << EOF
# Configuration de production - NE COMMITTEZ PAS CE FICHIER !

# Base de données RDS
DB_HOST=your-rds-endpoint.${REGION}.rds.amazonaws.com
POSTGRES_DB=n8n_prod_db
POSTGRES_USER=n8n_prod_user
POSTGRES_PASSWORD=${DB_PASSWORD}

# Configuration n8n
N8N_HOST=${DOMAIN_NAME:-your-domain.com}
N8N_PORT=5678
N8N_PROTOCOL=https
WEBHOOK_URL=https://${DOMAIN_NAME:-your-domain.com}/webhook/

# Sécurité
N8N_JWT_SECRET=${JWT_SECRET}
N8N_SECURE_COOKIE=true

# Configuration des exécutions
EXECUTIONS_TIMEOUT=7200
EXECUTIONS_TIMEOUT_MAX=14400

# Logs
N8N_LOG_LEVEL=warn
N8N_LOG_OUTPUT=console

# Environnement
NODE_ENV=production
GENERIC_TIMEZONE=Europe/Paris

# Redis
REDIS_PASSWORD=${REDIS_PASSWORD}
EOF

    echo "✅ Fichier .env de production créé"
    echo "⚠️  IMPORTANT: Modifiez les valeurs selon votre configuration AWS!"
}

# Fonction principale
main() {
    check_prerequisites
    create_aws_resources
    create_production_config
    create_production_env
    deploy_container
    
    echo ""
    echo "🎉 Déploiement terminé!"
    echo "=================================================="
    echo "📋 Prochaines étapes:"
    echo "1. Connectez-vous à votre instance EC2"
    echo "2. Clonez votre repository Git sur l'instance"
    echo "3. Copiez .env.production vers .env"
    echo "4. Modifiez les valeurs dans .env"
    echo "5. Configurez votre domaine et SSL"
    echo "6. Lancez: docker-compose -f docker-compose.prod.yml up -d"
    echo ""
    echo "🌐 Accès:"
    echo "- n8n: http://$PUBLIC_IP:5678 (ou https://votre-domaine.com)"
    echo "- pgAdmin: http://$PUBLIC_IP:5050 (pour le backup)"
    echo ""
    echo "📚 Documentation: https://docs.n8n.io/"
}

# Lancer le script
main "$@"
