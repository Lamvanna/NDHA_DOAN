"""
MEKONG FOOD AI - Admin activity log helper.
"""

import logging
from typing import Optional

from sqlalchemy.orm import Session

from app.models.models import ActivityLog, User

logger = logging.getLogger("mekong.activity")

VALID_ACTIONS = {"CREATE", "UPDATE", "DELETE", "TOGGLE", "ACTIVATE", "BROADCAST", "CONFIG"}


def log_activity(
    db: Session,
    admin: Optional[User],
    action: str,
    entity: str,
    entity_id: Optional[int] = None,
    description: str = "",
) -> None:
    """Persist one admin action. Never raises: an audit failure must not break the main operation.
    Call it AFTER the main change has been committed (it commits on its own)."""
    try:
        admin_id = admin.id if admin is not None else None
        try:
            eid = int(entity_id) if entity_id is not None else None
        except (TypeError, ValueError):
            eid = None
        entry = ActivityLog(
            admin_id=admin_id,
            action=(action or "").upper()[:30],
            entity=(entity or "")[:50],
            entity_id=eid,
            description=(description or "")[:1000],
        )
        db.add(entry)
        db.commit()
    except Exception:  # pragma: no cover - defensive
        db.rollback()
        logger.exception("Không ghi được nhật ký hoạt động (%s %s #%s)", action, entity, entity_id)
