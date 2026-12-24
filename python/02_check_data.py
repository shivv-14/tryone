# Project 1 - step 2: check duplicates, missing values and totals
# Run from the project folder:  python python/02_check_data.py
import pandas as pd

RAW = "data/raw/Quarterly general insurance performance statistics database September 2023 to June 2026.xlsx"
q = pd.read_csv("data/clean/dim_quarter.csv")
c = pd.read_csv("data/clean/dim_class.csv")
s = pd.read_csv("data/clean/dim_state.csv")
nat = pd.read_csv("data/clean/fact_national.csv")
st = pd.read_csv("data/clean/fact_state.csv")
raw = pd.read_excel(RAW, sheet_name="Database")

print("---- duplicates ----")
print("raw rows fully repeated :", raw.duplicated().sum())
print("fact_national duplicates:", nat.duplicated(["quarter_id", "class_id"]).sum())
print("fact_state duplicates   :", st.duplicated(["quarter_id", "class_id", "state_id"]).sum())

print("\n---- row counts ----")
print("fact_national", len(nat), "expected", 11 * 18)
print("fact_state   ", len(st), "expected", 11 * 16 * 8)

print("\n---- missing (masked) values ----")
print(nat[["revenue", "claims", "expense", "service_result"]].isna().sum())
print(st[["revenue", "claims"]].isna().sum())

nat = nat.merge(q).merge(c)
st = st.merge(q).merge(c).merge(s)
direct = nat[nat["class_group"] == "Direct insurance"].copy()


def ratio(data, top, bottom="revenue"):
    """total / total, using only rows where both numbers are known"""
    ok = data.dropna(subset=[top, bottom])
    return ok[top].sum() / ok[bottom].sum()


print("\n---- totals ----")
# our revenue - expense should equal the result APRA prints
known = nat.dropna(subset=["revenue", "expense", "service_result"])
gap = (known["revenue"] - known["expense"] - known["service_result"]).abs()
print("rows compared:", len(known), " largest gap (A$):", gap.max())

both = direct.dropna(subset=["revenue", "expense"])
all3 = direct.dropna(subset=["revenue", "expense", "claims"])
house = st[(st["class_name"] == "Householders") & (st["state_name"] == "Queensland")]

results = {
    "Quarters": direct["quarter_id"].nunique(),
    "Insurance revenue (bn)": direct["revenue"].sum() / 1e9,
    "Loss ratio": ratio(direct, "claims"),
    "Combined ratio": ratio(direct, "expense"),
    "Service result (bn)": (both["revenue"] - both["expense"]).sum() / 1e9,
    "QLD Householders storm": ratio(house[house["season"] == "Storm"], "claims"),
    "QLD Householders cool": ratio(house[house["season"] == "Cool"], "claims"),
    "Combined ratio if claims +10%": (all3["expense"].sum() + 0.10 * all3["claims"].sum()) / all3["revenue"].sum(),
    "Claims rise that gives 100%": (all3["revenue"].sum() - all3["expense"].sum()) / all3["claims"].sum(),
}
dn = direct[["revenue", "claims", "expense", "service_result"]].isna()
ds = st[["revenue", "claims"]].isna()
results["Masked values (direct)"] = dn.sum().sum() + ds.sum().sum()
results["Values checked (direct)"] = dn.size + ds.size
results["Masked share"] = results["Masked values (direct)"] / results["Values checked (direct)"]

print("\n---- main results (direct insurance) ----")
for k, v in results.items():
    print(f"{k:32} {v:.4f}")
pd.Series(results, name="python_value").rename_axis("check").to_csv("data/clean/python_results.csv")

# which classes move the most?
direct["loss_ratio"] = direct["claims"] / direct["revenue"]
direct["combined_ratio"] = direct["expense"] / direct["revenue"]
rows = []
for name, g in direct.groupby("class_name"):
    rows.append([name, ratio(g, "claims"), ratio(g, "expense"), g["loss_ratio"].min(), g["loss_ratio"].max(),
                 g["loss_ratio"].std(), (g["combined_ratio"] > 1).sum()])
risk = pd.DataFrame(rows, columns=["class_name", "loss_ratio", "combined_ratio", "lowest", "highest",
                                   "movement", "quarters_over_100"])
risk = risk.sort_values("movement", ascending=False)
risk.insert(0, "rank", range(1, len(risk) + 1))
print("\n---- classes by how much the loss ratio moves ----")
print(risk.round(3).to_string(index=False))
risk.to_csv("data/clean/python_class_risk.csv", index=False)
