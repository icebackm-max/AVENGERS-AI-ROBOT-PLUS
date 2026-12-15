# Starter implementation notes

The initial README in this repository is preserved. This file records the first technical baseline.

- MT5 Pro is the first broker/account test target.
- Account currency is read from MT5 at runtime; the design does not assume USD or ZAR.
- The scanner enumerates symbols exposed by the connected MT5 terminal. Add symbols to Market Watch or use the all-symbol setting.
- SyntX is a separate research profile. Validate contract specs and behaviour before applying any strategy.
- The EA currently scans and logs symbol metadata only. It does not place orders.
- The backend score is a transparent placeholder, not machine learning and not a prediction probability.
- The backend is not a low-latency execution dependency. Cloud requests must never block per-tick trading logic.
