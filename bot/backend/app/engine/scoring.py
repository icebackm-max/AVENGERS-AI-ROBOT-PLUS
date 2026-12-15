def score_market_snapshot(data: dict) -> dict:
    """Transparent baseline score; not a trained AI model or win probability."""
    if data["atr_points"] <= 0:
        return {"symbol": data["symbol"], "decision": "SKIP", "score": 0, "reason": "Invalid ATR"}
    spread_ratio = data["spread_points"] / data["atr_points"]
    if spread_ratio > 0.20:
        return {"symbol": data["symbol"], "decision": "SKIP", "score": 0,
                "reason": "Spread too large relative to ATR",
                "spread_to_atr": round(spread_ratio, 4)}
    weights = {"trend_strength": 0.35, "momentum_strength": 0.25, "structure_quality": 0.40}
    score = round(sum(float(data[k]) * w for k, w in weights.items()) * 100, 1)
    profile = "synthetic_research" if data.get("is_synthetic") else "fx_cfd_research"
    return {"symbol": data["symbol"], "timeframe": data["timeframe"], "profile": profile,
            "decision": "WATCH" if score >= 55 else "SKIP", "score": score,
            "score_is_win_probability": False,
            "reason": "Research score only; confirm with data freshness, strategy and local risk checks",
            "spread_to_atr": round(spread_ratio, 4)}
