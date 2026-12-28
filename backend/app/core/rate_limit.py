"""
MEKONG FOOD AI - In-memory sliding-window rate limiter (no extra dependency).

Usage as a FastAPI dependency:
    @router.post("/login", dependencies=[Depends(login_limiter)])

Note: state is per-process. With several workers each worker keeps its own counters.
"""

import threading
import time
from collections import deque
from typing import Deque, Dict, Tuple

from fastapi import HTTPException, Request

from app.core.config import settings


def get_client_ip(request: Request) -> str:
    """Resolve the client IP. Behind a proxy (Render) the rightmost X-Forwarded-For hop
    is the address appended by the trusted proxy, so it cannot be spoofed by the client."""
    if settings.TRUST_PROXY_HEADERS:
        xff = request.headers.get("x-forwarded-for")
        if xff:
            parts = [p.strip() for p in xff.split(",") if p.strip()]
            if parts:
                return parts[-1]
        real_ip = request.headers.get("x-real-ip")
        if real_ip:
            return real_ip.strip()
    return request.client.host if request.client else "unknown"


class RateLimiter:
    def __init__(self, name: str, max_requests: int, window_seconds: int = 60, message: str = ""):
        self.name = name
        self.max_requests = max_requests
        self.window_seconds = window_seconds
        self.message = message or "Bạn thao tác quá nhanh. Vui lòng thử lại sau {retry} giây."
        self._hits: Dict[str, Deque[float]] = {}
        self._lock = threading.Lock()

    def hit(self, key: str) -> Tuple[bool, int]:
        """Register one request for `key`. Returns (allowed, retry_after_seconds)."""
        now = time.monotonic()
        cutoff = now - self.window_seconds
        with self._lock:
            dq = self._hits.get(key)
            if dq is None:
                dq = deque()
                self._hits[key] = dq
            while dq and dq[0] <= cutoff:
                dq.popleft()
            if len(dq) >= self.max_requests:
                retry_after = max(1, int(dq[0] + self.window_seconds - now) + 1)
                return False, retry_after
            dq.append(now)
            if len(self._hits) > 10000:
                self._purge(cutoff)
            return True, 0

    def _purge(self, cutoff: float) -> None:
        for k in [k for k, v in self._hits.items() if not v or v[-1] <= cutoff]:
            self._hits.pop(k, None)

    def reset(self) -> None:
        with self._lock:
            self._hits.clear()

    async def __call__(self, request: Request) -> None:
        allowed, retry_after = self.hit(get_client_ip(request))
        if not allowed:
            raise HTTPException(
                status_code=429,
                detail=self.message.format(retry=retry_after),
                headers={"Retry-After": str(retry_after)},
            )


login_limiter = RateLimiter(
    "login", 10, 60,
    "Bạn đã đăng nhập quá nhiều lần. Vui lòng thử lại sau {retry} giây.",
)
register_limiter = RateLimiter(
    "register", 5, 60,
    "Bạn đã đăng ký quá nhiều lần. Vui lòng thử lại sau {retry} giây.",
)
predict_limiter = RateLimiter(
    "predict", 20, 60,
    "Bạn đã gửi quá nhiều ảnh nhận dạng. Vui lòng thử lại sau {retry} giây.",
)

ALL_LIMITERS = (login_limiter, register_limiter, predict_limiter)
