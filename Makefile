.PHONY: up down init test rotate audit-report status clean security-scan gitleaks

up:
	cp docker-compose.override.yml.example docker-compose.override.yml 2>/dev/null || true
	docker compose up -d
	@echo "Waiting for Vault to be healthy..."
	@until docker compose exec vault vault status 2>/dev/null | grep -q "Sealed.*false"; do sleep 2; done
	@echo "Vault is ready"

down:
	docker compose down

init:
	docker compose exec vault /vault/scripts/init-vault.sh
	docker compose exec vault /vault/scripts/setup-secrets-engines.sh
	docker compose exec vault /vault/scripts/setup-approle.sh
	docker compose exec vault /vault/scripts/setup-policies.sh
	docker compose exec vault /vault/scripts/setup-database-engine.sh
	docker compose exec vault /vault/scripts/setup-transit.sh
	docker compose exec vault /vault/scripts/seed-secrets.sh

test:
	docker compose exec app python -m pytest tests/ -v --tb=short

rotate:
	@test -n "$(SECRET)" || (echo "Usage: make rotate SECRET=secret/database FIELD=password" && exit 1)
	docker compose exec vault /vault/scripts/rotate-kv-secret.sh $(SECRET) $(FIELD)

audit-report:
	docker compose exec app python3 scripts/audit-report.py /vault/audit/audit.log

status:
	@echo "=== Vault Status ==="
	docker compose exec vault vault status
	@echo ""
	@echo "=== Container Health ==="
	docker compose ps

security-scan:
	docker run --rm -v $(PWD):/src aquasec/trivy fs --severity HIGH,CRITICAL /src
	docker compose exec app python -m bandit -r app/ -ll

gitleaks:
	docker run --rm -v $(PWD):/repo zricethezav/gitleaks:latest detect --source /repo --verbose

clean:
	@read -p "This will remove containers, volumes, and vault/init/. Continue? [y/N] " confirm; \
	[ "$$confirm" = "y" ] || exit 1
	docker compose down -v
	rm -rf vault/init/
	rm -f audit/*.log
	@echo "Clean complete"
