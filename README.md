# Projet Terraform - Etape 1

## Objectif

Cette premiere etape met en place une preuve de concept simple pour heberger
l'application web des dossiers etudiants sur AWS. L'application et la base de
donnees sont installees sur une seule instance EC2 Ubuntu dans un subnet public.

## Schema d'architecture

```mermaid
flowchart TD
    users[Utilisateurs Internet] --> igw[Internet Gateway]
    igw --> vpc[VPC 10.0.0.0/16]
    vpc --> subnet[Subnet public 10.0.1.0/24]
    subnet --> sg[Security Group HTTP 80]
    sg --> ec2[EC2 Ubuntu t2.micro]
    ec2 --> app[Application web + base de donnees locale]
```

```text
Utilisateurs Internet
        |
        v
Internet Gateway
        |
        v
VPC 10.0.0.0/16
        |
        v
Subnet public 10.0.1.0/24
        |
        v
Security Group: HTTP 80 depuis Internet
        |
        v
EC2 Ubuntu t2.micro
Application web + base de donnees locale
```

## Infrastructure creee

- 1 VPC dedie : `10.0.0.0/16`
- 1 Internet Gateway pour l'acces Internet
- 1 subnet public : `10.0.1.0/24`
- 1 table de routage publique avec une route vers Internet
- 1 security group autorisant uniquement le trafic HTTP entrant sur le port 80
- 1 instance EC2 Ubuntu `t2.micro`
- 1 script `userdata.sh` qui installe l'application fournie par AWS Academy

## Commandes de deploiement

Depuis la racine du projet :

```bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

Apres le deploiement, Terraform affiche deux sorties :

- `public_ip` : adresse IP publique de l'instance EC2
- `application_url` : URL HTTP a ouvrir dans le navigateur

## Tests fonctionnels

Pour valider l'etape 1, ouvrir l'URL affichee par Terraform :

```text
http://ADRESSE_IP_PUBLIQUE
```

Tests a effectuer :

- afficher la liste des dossiers etudiants
- ajouter un dossier etudiant
- modifier un dossier existant
- supprimer un dossier

## Choix techniques

Cette architecture est volontairement simple pour valider rapidement que
l'application fonctionne dans AWS. Elle respecte le besoin principal de la phase
1 : disposer d'une application web accessible depuis Internet sur une machine
virtuelle creee par Terraform.

Limites connues :

- l'application et la base de donnees sont sur la meme instance
- il n'y a pas encore de haute disponibilite
- il n'y a pas encore d'equilibreur de charge
- la base de donnees n'est pas encore separee dans Amazon RDS

Ces limites seront corrigees dans les etapes suivantes du projet.






# Projet Terraform - Etape 2

## Objectif

Cette deuxieme etape separe les composants de l'application. Le serveur web
reste sur une instance EC2 publique, tandis que la base de donnees est deplacee
vers Amazon RDS MySQL dans des subnets prives. Les identifiants de connexion ne
sont plus stockes dans le code applicatif : ils sont stockes dans AWS Secrets
Manager.

## Schema d'architecture

```mermaid
flowchart TD
    users[Utilisateurs Internet] --> igw[Internet Gateway]
    igw --> public[Subnet public 10.0.1.0/24]
    public --> websg[Security Group Web: HTTP 80]
    websg --> ec2[EC2 Ubuntu - Application web]
    ec2 --> secret[AWS Secrets Manager: Mydbsecret]
    ec2 --> dbsg[Security Group DB: MySQL 3306 depuis Web SG]
    dbsg --> rds[(Amazon RDS MySQL - subnet prive)]
    public --> cloud9[Cloud9 pour commandes AWS CLI et migration]
```

```text
Internet
   |
   v
Internet Gateway
   |
   v
Subnet public
   |
   +--> EC2 Ubuntu : application web
   |        |
   |        +--> lecture du secret Mydbsecret
   |        |
   |        +--> connexion MySQL vers RDS sur le port 3306
   |
   +--> Cloud9 : commandes AWS CLI et migration

Subnets prives
   |
   v
Amazon RDS MySQL : base STUDENTS
```

## Infrastructure ajoutee

- 2 subnets prives pour heberger RDS dans un groupe de subnets
- 1 instance Amazon RDS MySQL non accessible depuis Internet
- 1 security group base de donnees autorisant MySQL depuis l'application web et depuis le VPC pour la migration Cloud9
- 1 secret Secrets Manager nomme `Mydbsecret`
- 1 secret Secrets Manager nomme `Mydbsecret` pour centraliser les identifiants RDS
- utilisation de Cloud9 ou d'un terminal AWS CLI existant pour la migration
- 1 instance EC2 applicative utilisant le script phase 3
- 1 service `systemd` pour demarrer automatiquement l'application web sur le port `80`

## Securite

- La base RDS est privee : `publicly_accessible = false`
- Le port MySQL `3306` n'est pas expose a Internet
- Pendant la POC, Cloud9 peut utiliser le port `3306` depuis le VPC pour migrer les donnees
- L'application web reste accessible publiquement seulement en HTTP sur le port `80`
- Les identifiants de base de donnees sont stockes dans Secrets Manager
- Le mot de passe RDS est genere automatiquement par Terraform avec `random_password`
- Dans l'environnement AWS Academy, la creation et l'attachement de roles IAM peuvent etre limites. Le secret est cree par Terraform, et l'acces applicatif depend des droits fournis par le lab.
- Pour fiabiliser le demarrage dans le lab, Terraform injecte aussi les variables d'environnement DB dans le service applicatif.

## Commandes de deploiement

Depuis la racine du projet :

```bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

Apres le deploiement, Terraform affiche notamment :

- `application_url` : URL publique de l'application
- `rds_endpoint` : endpoint prive de la base RDS
- `database_secret_name` : nom du secret utilise par l'application
- `phase1_private_ip` : adresse IP privee de l'instance web

## Migration des donnees

La migration se fait depuis Cloud9 si l'environnement est deja fourni par
l'atelier, ou depuis un terminal AWS CLI ayant acces au VPC. Dans cette version
simplifiee, Cloud9 n'est pas cree par Terraform afin d'eviter les limites EC2 de
l'environnement AWS Academy.

Exporter les donnees depuis l'ancienne instance EC2 de l'etape 1, si elle est
encore disponible ou si une sauvegarde a ete faite avant remplacement :

```bash
mysqldump -h <phase1_private_ip> -u nodeapp -p --databases STUDENTS > data.sql
```

Importer les donnees dans RDS :

```bash
mysql -h <rds_endpoint> -u nodeapp -p STUDENTS < data.sql
```

Le mot de passe de la base est stocke dans Secrets Manager dans le secret
`Mydbsecret`.

## Tests fonctionnels

Ouvrir l'URL affichee par Terraform :

```text
http://ADRESSE_IP_PUBLIQUE
```

Tests a effectuer :

- afficher les dossiers etudiants
- ajouter un dossier
- modifier un dossier
- supprimer un dossier
- verifier que l'application fonctionne apres separation de la base de donnees

## Choix techniques

Cette phase ameliore la phase 1 en decouplant la couche web et la couche base de
donnees. Pour respecter les limites EC2 de l'environnement AWS Academy, la POC
utilise une seule instance web active et externalise la base vers RDS. Amazon RDS
reduit l'administration de MySQL et ameliore la fiabilite de la base. Secrets
Manager evite de stocker les identifiants dans le code. Les subnets prives et
les security groups limitent l'exposition de la base de donnees au strict
necessaire.






# Projet Terraform - Etape 4

## Objectif

Cette etape prepare l'application pour un deploiement plus portable avec Docker.
L'application est conteneurisee dans une image Docker, puis l'image peut etre
stockee dans Amazon Elastic Container Registry afin d'etre reutilisee sur EC2 ou
dans une future phase avec un orchestrateur de conteneurs.

## Schema d'architecture

```mermaid
flowchart TD
    dev[Poste de developpement] --> build[Docker build]
    build --> image[Image Docker student-records]
    image --> ecr[Amazon ECR student-records-app]
    ecr --> ec2[Instance EC2]
    ec2 --> rds[(Amazon RDS MySQL)]
```

## Fichiers ajoutes

- `Dockerfile` : construit l'image de l'application Node.js
- `.dockerignore` : evite d'envoyer les fichiers Terraform sensibles au build Docker
- `.env.example` : exemple de variables d'environnement pour tester le conteneur
- `docker-compose.yml` : test local simple sur le port `8080`
- `aws_ecr_repository.student_records` : depot ECR cree par Terraform

## Preparation du code applicatif

Le `Dockerfile` utilise le dossier local `code-inspect/resources/codebase_partner`,
qui contient le code fourni par AWS Academy. Si ce dossier n'existe pas encore,
extraire le fichier `code.zip` fourni par AWS dans le dossier `code-inspect`.

## Build de l'image

Depuis la racine du projet :

```bash
docker build -t student-records:phase4 .
```

## Test local

Creer un fichier `.env` a partir de `.env.example`, puis renseigner les valeurs
RDS affichees par Terraform ou utiliser une base MySQL de test.

```bash
docker compose up --build
```

L'application est ensuite accessible localement :

```text
http://localhost:8080
```

## Push vers Amazon ECR

Creer ou mettre a jour l'infrastructure :

```bash
terraform apply
terraform output ecr_repository_url
```

Connexion a ECR :

```bash
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <ecr_repository_url>
```

Tag et push de l'image :

```bash
docker tag student-records:phase4 <ecr_repository_url>:phase4
docker push <ecr_repository_url>:phase4
```

## Test sur une instance EC2

Sur une instance EC2 disposant de Docker et des droits AWS necessaires :

```bash
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <ecr_repository_url>
docker pull <ecr_repository_url>:phase4
docker run -d \
  --name student-records \
  -p 80:3000 \
  -e APP_DB_HOST=<rds_endpoint> \
  -e APP_DB_USER=nodeapp \
  -e APP_DB_PASSWORD=<mot_de_passe_rds> \
  -e APP_DB_NAME=STUDENTS \
  <ecr_repository_url>:phase4
```

## Choix techniques

Le conteneur utilise une image officielle Node.js et expose l'application sur le
port `3000`. Les informations de connexion a la base sont passees par variables
d'environnement, ce qui evite de les coder dans l'image Docker. L'image ECR peut
ensuite etre reutilisee dans une prochaine phase avec ECS, EKS ou un autre
orchestrateur.
