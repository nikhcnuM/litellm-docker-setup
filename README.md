# LiteLLM Docker Setup

Configuración de LiteLLM en Docker para usar múltiples proveedores de LLM (OpenAI, Anthropic, etc.) con una interfaz unificada.

## Requisitos

- Docker >= 29.2
- Docker Compose >= 2.0
- API keys de los proveedores que quieras usar

## Instalación Rápida

### 1. Configurar variables de entorno

```bash
cp .env.example .env
# Edita .env con tus API keys
nano .env
```

**Variables importantes:**
- `OPENAI_API_KEY`: Tu clave de OpenAI
- `ANTHROPIC_API_KEY`: Tu clave de Anthropic
- `LITELLM_MASTER_KEY`: Contraseña para acceso admin

### 2. Construir la imagen Docker

```bash
docker compose build
```

### 3. Iniciar los servicios

```bash
docker compose up -d
```

Esto levantará:
- **LiteLLM Proxy** en `http://localhost:8000`
- **Admin UI** en `http://localhost:4000`
- **PostgreSQL** en `localhost:5432` (para logging)

## Verificar Estado

```bash
# Ver logs
docker compose logs -f litellm

# Check health
curl http://localhost:8000/health

# Ver servicios corriendo
docker compose ps
```

## Usar LiteLLM

### Ejemplo 1: Curl

```bash
curl http://localhost:8000/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-4",
    "messages": [
      {"role": "user", "content": "Hola, ¿cómo estás?"}
    ]
  }'
```

### Ejemplo 2: Python

```python
from openai import OpenAI

# Apunta al proxy de LiteLLM
client = OpenAI(
    api_key="anything",  # No es usado por LiteLLM
    base_url="http://localhost:8000/v1"
)

response = client.chat.completions.create(
    model="claude-3-opus",
    messages=[
        {"role": "user", "content": "Hola"}
    ]
)
print(response.choices[0].message.content)
```

### Ejemplo 3: JavaScript/Node.js

```javascript
import OpenAI from "openai";

const openai = new OpenAI({
  apiKey: "anything",
  baseURL: "http://localhost:8000/v1",
});

const response = await openai.chat.completions.create({
  model: "claude-3-opus",
  messages: [
    { role: "user", content: "Hola" },
  ],
});

console.log(response.choices[0].message.content);
```

## Configuración Avanzada

### Habilitar Fallback Automático

Edita `litellm_config.yaml`:

```yaml
fallback_behavior: "exponential_backoff_retries"
general_settings:
  default_fallback_keys: ["gpt-4", "claude-3-opus", "gpt-3.5-turbo"]
```

Si un modelo falla, intentará el siguiente automáticamente.

### Agregar Más Modelos

Edita `litellm_config.yaml` en la sección `model_list`:

```yaml
- model_name: gemini-pro
  litellm_params:
    model: gemini-pro
    api_key: ${GOOGLE_API_KEY}
```

Luego reinicia:
```bash
docker compose restart litellm
```

### Habilitar Cache Redis

Descomentar en `litellm_config.yaml`:

```yaml
router_settings:
  enable_cache: true
  cache_type: redis
```

Agregar servicio Redis en `docker-compose.yml`.

### Cambiar Puerto

En `docker-compose.yml`, modifica:
```yaml
ports:
  - "8080:8000"  # Ahora en puerto 8080
```

## Monitoreo

### Ver logs en tiempo real
```bash
docker compose logs -f litellm
```

### Acceder a base de datos PostgreSQL
```bash
docker exec -it litellm-db psql -U litellm_user -d litellm_db

# Ver tabla de logs
SELECT * FROM litellm_logs LIMIT 10;
```

## Detener Servicios

```bash
# Pausar sin eliminar datos
docker compose stop

# Reiniciar
docker compose start

# Detener y eliminar contenedores
docker compose down

# Eliminar todo incluyendo volúmenes
docker compose down -v
```

## Troubleshooting

### Error: "Connection refused"
- Espera 10 segundos después de `docker compose up`
- Verifica: `docker compose ps`

### Error: "API Key invalid"
- Revisa que las keys en `.env` sean correctas
- Asegúrate de no tener espacios extra

### Error: "Database connection failed"
- Reinicia PostgreSQL: `docker compose restart postgres`
- Verifica logs: `docker compose logs postgres`

### Port 8000 ya está en uso
- Cambia en `docker-compose.yml`: `"8080:8000"`
- O mata el proceso: `lsof -i :8000` y `kill -9 PID`

## Conectar con OpenClaw

En tu configuración de OpenClaw, usa:

```yaml
llm_provider: "openai"
api_base: "http://localhost:8000/v1"
api_key: "anything"
model: "claude-3-opus"  # o cualquier modelo que hayas configurado
```

## Recursos Útiles

- [LiteLLM Docs](https://docs.litellm.ai/)
- [LiteLLM Proxy](https://docs.litellm.ai/docs/proxy/quick_start)
- [Modelos Soportados](https://docs.litellm.ai/docs/providers)
- [OpenClaw Docs](https://docs.openclaw.ai/)

## Seguridad en Producción

Antes de deployar en producción:

1. **Cambiar master key** en `.env`
2. **Habilitar autenticación** en `litellm_config.yaml`:
   ```yaml
   proxy_settings:
     skip_auth: false
   ```
3. **Usar HTTPS** con reverse proxy (nginx)
4. **Limitar acceso** con firewall
5. **Cambiar contraseña PostgreSQL**
6. **Usar secrets management** (AWS Secrets, HashiCorp Vault)
