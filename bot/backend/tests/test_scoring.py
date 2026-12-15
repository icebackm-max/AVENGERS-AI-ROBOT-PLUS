from app.engine.scoring import score_market_snapshot

def sample(**updates):
    data = {"symbol":"EURUSD","timeframe":"M5","spread_points":8,"atr_points":100,
            "trend_strength":0.8,"momentum_strength":0.7,"structure_quality":0.9,
            "is_synthetic":False}
    data.update(updates)
    return data

def test_good_snapshot_is_watch():
    result = score_market_snapshot(sample())
    assert result["decision"] == "WATCH"
    assert result["score_is_win_probability"] is False

def test_wide_spread_is_skipped():
    assert score_market_snapshot(sample(spread_points=30))["decision"] == "SKIP"

def test_synthetic_profile_is_separate():
    assert score_market_snapshot(sample(is_synthetic=True))["profile"] == "synthetic_research"
