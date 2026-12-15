from fastapi import FastAPI
from pydantic import BaseModel, Field
from app.engine.scoring import score_market_snapshot

app = FastAPI(title="AVENGERS AI ROBOT+ API", version="0.1.0",
              description="Broker-neutral market research API; not an order execution service.")

class MarketSnapshot(BaseModel):
    symbol: str = Field(min_length=1, max_length=64)
    timeframe: str = Field(min_length=1, max_length=12)
    spread_points: float = Field(ge=0)
    atr_points: float = Field(gt=0)
    trend_strength: float = Field(ge=0, le=1)
    momentum_strength: float = Field(ge=0, le=1)
    structure_quality: float = Field(ge=0, le=1)
    is_synthetic: bool = False

@app.get("/health")
def health():
    return {"status": "ok", "service": "avengers-ai-robot-plus", "version": "0.1.0"}

@app.post("/v1/analyse")
def analyse(snapshot: MarketSnapshot):
    """Return a transparent setup-quality score, not a win probability."""
    return score_market_snapshot(snapshot.model_dump())
