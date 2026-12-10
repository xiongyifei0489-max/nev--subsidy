# Subsidy Withdrawal and R&D in China's Electric-Vehicle Supply Chain

**Yifei Xiong** · IESR, Jinan University · [paper](nev_subsidy_rd_paper.pdf)

China cut NEV purchase subsidies by ~50% in 2019 and abolished them in 2022. Does withdrawal reduce R&D (liquidity channel) or force it up (competition-escape channel)?

The conventional design — pure-play NEV makers as treated, traditional automakers as controls — is **not identified here**: SAIC, Geely, Great Wall, Changan and GAC all sell electric vehicles and faced the same national withdrawal on the same date. With no untreated firms and no staggered adoption, the only usable variation is **treatment intensity**. Exposure is the first principal component of three pre-2019 proxies (2018 NEV revenue share hand-coded from segment disclosures, pre-period R&D intensity, supply-chain position); PC1 explains 62% of variance and correlates 0.93 with the hand-coded share. It is standardised, so β is the effect of a one-s.d. increase.

| Specification | Estimate | S.e. | p |
|---|---|---|---|
| Binary (pure-play vs. diversified) | −0.295 | 0.154 | 0.056 |
| Stratified, top vs. bottom tercile | −0.204 | 0.106 | 0.041¹ |
| **Continuous exposure × Post** | **−0.149** | 0.060 | 0.004¹ |
| Continuous, log R&D spending | −0.104 | 0.052 | 0.043 |
| Continuous, R&D / assets | −0.001 | 0.001 | 0.43 |

¹ wild cluster bootstrap, 1,999 Rademacher draws, null imposed.

Event study (base 2018): +0.070 in 2017, then −0.100, −0.118, −0.147, −0.180. No pre-trend; the gap widens rather than reversing. Robust to dropping BYD and CATL (−0.152) and to dropping the single charging firm (−0.151).

**Two caveats I would raise myself.** The effect is largest among component suppliers (−0.424) and absent among vehicle manufacturers (−0.122), the direct recipients — plausibly because the dual-credit mandate and infrastructure spending cushioned OEMs, but the data do not establish that. And in levels the estimate is zero while in logs it is −0.15: between 2017 and 2022 R&D spending in the top tercile grew 6.6-fold and revenue 6.4-fold, so **intensity ratios are not informative during a demand boom of that size.** 30 firms, working paper, not peer reviewed.

## Run

```bash
pip install pandas numpy "statsmodels>=0.15"
python3 python_replication.py
```

Every coefficient above is printed by `python_replication.py` from `firm_year_panel.csv`; nothing is hard-coded. Data are public disclosures pulled from the East Money database via `akshare`; the NEV revenue share is hand-coded to the nearest 10 percentage points and is the main measurement judgement in the project.

## Stata

`stata_replication.do` replicates `python_replication.py` end to end (PCA, clustered FE regressions, event study, and a
hand-written wild cluster bootstrap) with no `ssc install` dependencies. Output goes to
`stata_replication.log`. Nothing is hard-coded: every coefficient is estimated.
