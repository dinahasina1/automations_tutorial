# 🤖 Serveur d'Automatisation n8n

Ce projet réunit une configuration Docker complète pour déployer votre propre serveur d'automatisation n8n avec PostgreSQL et pgAdmin, ainsi que des scripts pour le déploiement sur AWS.

## 📋 Ce qui est inclus

- ✅ **Dockerfile** optimisé pour n8n avec outils AWS
- ✅ **Docker Compose** avec n8n, PostgreSQL, pgAdmin et Redis
- ✅ **Configuration environnement** (.env)
- ✅ **Script de déploiement AWS** automatique
- ✅ **Support SSL/HTTPS** pour la production
- ✅ **Monitoring et logs** configurés

## 🚀 Démarrage rapide (Développement local)

### Prérequis
```bash
# Installer Docker et Docker Compose
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER

# Installer Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/download/v2.20.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose
```

### 1. Configuration initiale
```bash
# Cloner ou télécharger ce projet
cd automations

# Copier la configuration
cp env.example .env

# Modifier les valeurs dans .env selon vos besoins
nano .env
```

### 2. Lancement des services
```bash
# Construire et démarrer tous les services
docker-compose up -d

# Voir les logs
docker-compose logs -f n8n
```

### 3. Accès aux services
- 🌐 **n8n**: http://localhost:5678
- 🗃️ **pgAdmin**: http://localhost:5050
  - Email: `admin@localhost.com`
  - Mot de passe: `admin123`

## 🔧 Configuration de n8n

### Première configuration
1. Ouvrez http://localhost:5678
2. Créez votre compte administrateur
3. Configurez votre workspace

### Bases de données disponibles
Le docker-compose configure automatiquement :
- **PostgreSQL**: Base principale avec pgAdmin pour la gestion
- **Redis**: Cache pour améliorer les performances

### Outils AWS intégrés
- ✅ AWS CLI installé dans le conteneur
- ✅ SDK Python (boto3) pour les workflows
- ✅ Modules Node.js pour les intégrations cloud

## 🏗️ Déploiement AWS (Production)

### Prérequis AWS
```bash
# Installer AWS CLI
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Configurer vos credentials AWS
aws configure
```

### Déploiement automatique
```bash
# Assurez-vous d'avoir permis l'accès à deploy-aws.sh
chmod +x deploy-aws.sh

# Déployer (demande confirmation avant démarrage)
./deploy-aws.sh production
```

Le script va automatiquement :
1. ✅ Créer un VPC avec subnets publics/privés
2. ✅ Créer une instance EC2 avec Docker pré-installé
3. ✅ Configurer RDS PostgreSQL pour la production
4. ✅ Générer des certificats SSL automatiques
5. ✅ Configurer les Load Balancers

## 📁 Structure du projet

```
automations/
├── Dockerfile              # Image n8n optimisée
├── docker-compose.yml      # Configuration développement
├── docker-compose.prod.yml # Configuration production AWS
├── deploy-aws.sh           # Script de déploiement automatisé
├── env.example             # Template de configuration
├── .env                    # Vos variables d'environnement (à créer)
├── pgadmin-servers.json    # Configuration pgAdmin
└── README.md               # Ce fichier
```

## ⚙️ Variables d'environnement importantes

### Développement (.env)
```bash
# Base de données
POSTGRES_DB=n8n_db
POSTGRES_USER=n8n_user
POSTGRES_PASSWORD=votre_mot_de_passe

# n8n
N8N_HOST=localhost
N8N_PORT=5678
WEBHOOK_URL=http://localhost:5678/
```

### Production (.env.production)
```bash
# AWS
AWS_REGION=eu-west-3
DOMAIN_NAME=votre-domaine.com

# Sécurité
N8N_JWT_SECRET=votre_secret_jwt_long_et_securise
N8N_SECURE_COOKIE=true
```

## 🔐 Sécurité

### Développement
- Les mots de passe par défaut sont en sécurité pour le développement local uniquement
- Changez-les avant toute utilisation en accès distant

### Production
- ✅ Génération automatique de secrets sécurisés
- ✅ HTTPS/SSL configuré par défaut
- ✅ Cookies sécurisés activés
- ✅ Firewall AWS configuré
- ✅ Base de données sur subnet privé

## 🐛 Dépannage

### Problèmes courants

**n8n ne démarre pas:**
```bash
# Vérifier les logs
docker-compose logs n8n

# Redémarrer les services
docker-compose restart n8n
```

**Erreur de connexion à la base:**
```bash
# Vérifier que PostgreSQL est en cours d'exécution
docker-compose ps postgres

# Tester la connexion
docker-compose exec postgres psql -U n8n_user -d n8n_db
```

**Webhook ne fonctionne pas:**
```bash
# Vérifier l'URL webhook dans .env
echo $WEBHOOK_URL

# Redéfinir si nécessaire
WEBHOOK_URL=http://localhost:5678/
```

### Commandes utiles

```bash
# Sauvegarder la base de données
docker-compose exec postgres pg_dump -U n8n_user n8n_db > backup.sql

# Restaurer la base de données
docker-compose exec -T postgres psql -U n8n_user n8n_db < backup.sql

# Redémarrer un service spécifique
docker-compose restart n8n

# Voir l'utilisation des ressources
docker stats
```

## 📚 Ressources supplémentaires

### Documentation officielle
- [n8n Documentation](https://docs.n8n.io/)
- [Docker Documentation](https://docs.docker.com/)
- [AWS EC2 Documentation](https://docs.aws.amazon.com/ec2/)

### Intégrations populaires n8n
- 🔗 **APIs Web** (REST, GraphQL)
- 📧 **Email** (SMTP, Gmail, Outlook)
- 💾 **Bases de données** (MySQL, PostgreSQL, MongoDB)
- 📊 **Analyzers** (Google Analytics, Mixpanel)
- 🤖 **Chatbots** (Slack, Discord, Telegram)
- 📁 **Cloud Storage** (AWS S3, Google Drive, Dropbox)

## 🆘 Support

### Pour les débutants

**Concepts importants à comprendre :**
1. **Workflows** = Séries d'actions automatisées
2. **Triggers** = Événements qui démarrent un workflow
3. **Nodes** = Actions individuelles dans un workflow
4. **Credentials** = Authentifications sécurisées

**Premiers workflows à essayer :**
1. 📧 Notification Slack à chaque nouveau formulaire soumis
2. 📊 Rapports automatiques quotidiens par email
3. 🔄 Synchronisation de données entre bases de données
4. 📱 Transfert automatique de fichiers vers cloud storage

### Liens utiles
- [n8n Community](https://community.n8n.io/)
- [n8n GitHub](https://github.com/n8n-io/n8n)
- [Workflows Templates](https://n8n.io/workflows/)

---

## 🎯 Prochaines étapes suggérées

1. **Tester localement** : Configurez quelques workflows simples
2. **Configurer SSL** : Ajoutez votre domaine et certificat
3. **Monitorer** : Configurez des alertes et logs
4. **Automatiser les sauvegardes** : Cron jobs pour RDS
5. **Scaling** : Configurez Load Balancer pour haute disponibilité

**Bon automatisation ! 🚀**
