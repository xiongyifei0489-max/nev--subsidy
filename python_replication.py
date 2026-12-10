"""Subsidy withdrawal and R&D in China's NEV supply chain, 2017-2022.
Run: python3 python_replication.py      (requires pandas, numpy, statsmodels>=0.15)
Input: firm_year_panel.csv (30 firms x 6 years). All numbers printed below appear in nev_subsidy_rd_paper.pdf."""
import pandas as pd, numpy as np, statsmodels.formula.api as smf

d = pd.read_csv("firm_year_panel.csv", dtype={"code": str})
d["lnratio"] = np.log(d.rd / d.rev)
d["rd_ta"] = d.rd / d.ta
d["post"] = (d.year >= 2019).astype(int)
X = "ln_size + roa + lev"
CTRL = X + " + C(code) + C(year)"
srr = "lnratio ~ " + CTRL                                              # restricted, null imposed
ur = "lnratio ~ pc_index:post + " + CTRL
sur = "lnratio ~ t:post + " + CTRL

def fit(rhs, y="lnratio", df=d):
    return smf.ols(f"{y} ~ {rhs} + {X} + C(code) + C(year)", data=df) \
             .fit(cov_type="cluster", cov_kwds={"groups": df.code})

def show(tag, m, k):
    b, se, p = m.params[k], m.bse[k], m.pvalues[k]
    print(f"{tag:28s} {b:+.3f} ({se:.3f})  p={p:.3f}  N={int(m.nobs)}")

def wild(df, ur, rr, key, m, reps=1999, seed=1):
    """Wild cluster bootstrap p-value, Rademacher weights, null imposed."""
    rng = np.random.default_rng(seed)
    res = smf.ols(rr, data=df).fit().resid; fitted = df.lnratio - res; bs = []
    for _ in range(reps):
        w = pd.Series({c: rng.choice([-1.0, 1.0]) for c in df.code.unique()})
        df["yy"] = fitted + res * df.code.map(w).values
        bs.append(smf.ols(ur.replace("lnratio", "yy"), data=df).fit().params[key])
    return float((np.abs(bs) >= abs(m.params[key])).mean())

print("--- 1. conventional binary DiD (pure-play vs diversified): null")
show("pure x post", fit("pure:post"), "pure:post")

print("\n--- 2. stratified: top vs bottom exposure tercile")
sub = d[d.ter.isin(["High", "Low"])].copy(); sub["t"] = (sub.ter == "High").astype(int)
m = fit("t:post", df=sub); show("High vs Low", m, "t:post")

print(f"{'  wild bootstrap p':28s} {wild(sub, sur, srr, 't:post', m, seed=7):.3f}")

print("\n--- 3. continuous exposure x post (main specification)")
show("exposure x post", fit("pc_index:post"), "pc_index:post")
m = fit("pc_index:post")
print(f"{'  95% CI':28s} [{m.conf_int().loc['pc_index:post',0]:+.3f}, {m.conf_int().loc['pc_index:post',1]:+.3f}]")
print(f"{'  wild bootstrap p':28s} {wild(d, ur, srr, 'pc_index:post', m, seed=2026):.3f}")
print("\n--- 4. event study (base 2018): no pre-trend, widening gap")
for y in [2017, 2019, 2020, 2021, 2022]:
    d[f"e{y}"] = (d.year == y).astype(int)
m = fit("pc_index:e2017+pc_index:e2019+pc_index:e2020+pc_index:e2021+pc_index:e2022")
for y in [2017, 2019, 2020, 2021, 2022]:
    show(f"  {y}", m, f"pc_index:e{y}")

print("\n--- 5. other outcomes and robustness")
show("log R&D spending", fit("pc_index:post", "lnrd"), "pc_index:post")
show("R&D/assets", fit("pc_index:post", "rd_ta"), "pc_index:post")
show("drop BYD & CATL", fit("pc_index:post", df=d[~d.name.isin(["比亚迪", "宁德时代"])]), "pc_index:post")
show("drop charging firm", fit("pc_index:post", df=d[d.sector != "Charging"]), "pc_index:post")
