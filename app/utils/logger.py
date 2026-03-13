import logging
import os

import structlog

SECRET_FIELD_PATTERNS = ("password", "secret", "token", "key", "credential", "passwd")


def _redact_secrets(logger, method, event_dict):
    for field in list(event_dict.keys()):
        if any(p in field.lower() for p in SECRET_FIELD_PATTERNS):
            event_dict[field] = "[REDACTED]"
    return event_dict


def configure_logging():
    log_level = logging.DEBUG if os.getenv("APP_ENV") == "development" else logging.INFO

    structlog.configure(
        processors=[
            structlog.stdlib.filter_by_level,
            structlog.stdlib.add_logger_name,
            structlog.stdlib.add_log_level,
            structlog.stdlib.PositionalArgumentsFormatter(),
            structlog.processors.TimeStamper(fmt="iso"),
            _redact_secrets,
            structlog.processors.StackInfoRenderer(),
            structlog.processors.format_exc_info,
            structlog.processors.JSONRenderer(),
        ],
        wrapper_class=structlog.stdlib.BoundLogger,
        context_class=dict,
        logger_factory=structlog.stdlib.LoggerFactory(),
        cache_logger_on_first_use=True,
    )

    logging.basicConfig(level=log_level)


configure_logging()


def get_logger(name: str):
    return structlog.get_logger(name)
