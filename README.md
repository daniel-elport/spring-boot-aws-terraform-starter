# Spring Boot AWS Terraform Starter

[![CI](https://github.com/daniel-elport/spring-boot-aws-terraform-starter/actions/workflows/ci.yml/badge.svg)](https://github.com/daniel-elport/spring-boot-aws-terraform-starter/actions/workflows/ci.yml)

A Spring Boot service with PostgreSQL that goes from an empty AWS account to a monitored URL. Terraform builds the
infrastructure, GitHub Actions deploys without a stored AWS key, and one command removes everything again.

![Architecture](docs/architecture.svg)

**Java 21 · Spring Boot 4 · PostgreSQL 17 · ECS Fargate on Graviton · Terraform · GitHub Actions**

## Run it locally

You need Java 21 and Docker. PostgreSQL starts with the application.

```bash
./mvnw spring-boot:run
curl -X POST localhost:8080/api/notes -H 'Content-Type: application/json' \
     -d '{"title": "Hello", "body": "It works"}'
```

The API is documented at <http://localhost:8080/swagger-ui.html>.

## What is in it

| Topic | How it is solved |
| --- | --- |
| Database password | RDS creates and rotates it. The service reads it from Secrets Manager when it connects, so a rotation needs no redeployment. [A test](src/test/java/com/codesmart/starter/PasswordRotationTest.java) changes the password of a running database to prove it. |
| Deployment | GitHub Actions signs in with a short-lived token. The role only accepts the main branch of this one repository. |
| Pipeline permissions | It may create roles for the service, but only inside a [permissions boundary](infra/bootstrap/github.tf). It cannot create an administrator. |
| Bad releases | ECS puts the previous version back. The pipeline then checks which version is really running and fails if it is the old one. |
| Monitoring | A canary calls the API from outside every five minutes. Alarms cover what users notice: errors, slow responses, no answer. |
| Container | Runs as non-root on a read-only filesystem. |
| Infrastructure tests | [`terraform test`](infra/tests/security.tftest.hcl) checks the security rules on every push, without an AWS account. |

## Deploy it

You need Terraform 1.11 or newer, `jq`, the GitHub CLI and AWS credentials with administrator access.

**1. Prepare the account, once.** This creates the state bucket, the image registry and the role for GitHub.

```bash
cd infra/bootstrap
cat > terraform.tfvars <<EOF
github = $(gh repo view --json owner,name --jq '.owner.login + "/" + .name' | xargs -I{} \
  gh api repos/{} --jq '{owner: .owner.login, owner_id: "\(.owner.id)", repository: .name, repository_id: "\(.id)"}')
EOF
terraform init
terraform apply
```

Keep the local `terraform.tfstate` of this step. Everything else is stored in the bucket.

If the account already has an identity provider for GitHub, import it first:
`terraform import aws_iam_openid_connect_provider.github <its ARN>`.

**2. Hand the values to GitHub.** They are names, not secrets.

```bash
terraform output -json github_variables | jq -r 'to_entries[] | "\(.key)=\(.value)"' > /tmp/variables.env
gh variable set --env-file /tmp/variables.env
```

Set `ALARM_EMAIL` as well if you want to be notified.

**3. Deploy.**

```bash
gh workflow run deploy.yml
```

The first run takes a while because RDS has to create the database. The URL appears in the summary of the run.

### Use your own domain

Request a certificate in ACM, set `domain` with its name and ARN, and point a CNAME at the `load_balancer` output.
Port 80 then redirects to HTTPS. **Without a domain the service is public over plain HTTP and has no login.** That is
fine for a look around and nothing else.

### Remove it

```bash
cd infra
terraform init -backend-config=bucket=<state bucket> -backend-config=region=eu-central-1
terraform destroy -var image=none
```

The bootstrap part stays, so you can deploy again later. It costs next to nothing. To remove it too, empty the state
bucket and run `terraform destroy` in `infra/bootstrap`.

### Ask an agent how it is doing

[aws-health-monitor-agent](https://github.com/daniel-elport/aws-health-monitor-agent) explains in plain words what is
wrong with a service. The output `health_monitor_agent` contains everything it needs to watch this one.

## What it costs

Load balancer, database, container and canary are billed while they exist, whether anyone uses them or not. My estimate
for Frankfurt is 60 to 80 US dollars a month. Check it with the [AWS calculator](https://calculator.aws), and destroy
the stack when you are done.

## Decisions worth knowing

**No NAT gateway.** Tasks run in public subnets with a public IP and reach AWS directly. Their security group only
accepts the load balancer, so they are not reachable from the internet. This saves the fixed price of a NAT gateway. If
your rules forbid public IPs, move the tasks to private subnets and add one.

**The database is small and in one zone.** For production, set `protect_data = true`, choose a larger instance and turn
on Multi-AZ.

**Migrations run at startup.** Liquibase holds a lock, so two tasks do not collide. During a deployment the old version
still runs on the new schema, so add columns first and drop them in a later release.

**One task by default.** Auto scaling goes up to three under load. Set the minimum to two if a short gap during a zone
failure is not acceptable.

## Make it yours

Delete the package [`note`](src/main/java/com/codesmart/starter/note) with its test, replace the first changeset and
change the path the [canary](infra/modules/observability/canary/index.js) checks. Pick another name with the variable
`name`, in both Terraform directories.

## License

[MIT](LICENSE)
