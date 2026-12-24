# Project 1 - step 1: clean the APRA data and make the star schema files
# Run from the project folder:  python python/01_clean_data.py
import pandas as pd

RAW = "data/raw/Quarterly general insurance performance statistics database September 2023 to June 2026.xlsx"
CLEAN = "data/clean/"

df = pd.read_excel(RAW, sheet_name="Database")
print("Rows in raw file:", len(df))

# only these 6 data items are used in the dashboard
national_items = {
    "Insurance revenue, by class of business": "revenue",
    "Insurance service expense -  Incurred claims, by class of business": "claims",
    "Insurance service expense, by class of business": "expense",
    "Insurance service result before reinsurance contracts held, by class of business": "service_result",
}
state_items = {
    "Insurance revenue, by class of business and state/territory": "revenue",
    "Incurred claims, by class of business and state/territory": "claims",
}

df = df.rename(columns={
    "Reporting Period": "quarter_end",
    "Data item": "data_item",
    "Class of business": "class_name",
    "Class of business category": "class_category",
    "Class of business group": "class_group",
    "State and territory": "state_name",
    "Value": "value",
})
df = df[["quarter_end", "data_item", "class_name", "class_category", "class_group", "state_name", "value"]]
df = df[df["data_item"].isin(list(national_items) + list(state_items))].copy()
print("Rows used:", len(df))

# * means APRA has hidden the value. It is not zero, so it becomes null.
df["is_masked"] = (df["value"] == "*").astype(int)
df["value"] = pd.to_numeric(df["value"].where(df["value"] != "*"))

# ---------- dimension tables ----------
dim_quarter = df[["quarter_end"]].drop_duplicates().sort_values("quarter_end").reset_index(drop=True)
dim_quarter.insert(0, "quarter_id", dim_quarter.index + 1)
dim_quarter["quarter_label"] = dim_quarter["quarter_end"].dt.strftime("%b %Y")
# Australian financial year ends on 30 June
fy = dim_quarter["quarter_end"].dt.year + (dim_quarter["quarter_end"].dt.month > 6)
dim_quarter["financial_year"] = "FY" + fy.astype(str)
dim_quarter["season"] = dim_quarter["quarter_end"].dt.month.map({12: "Storm", 3: "Storm", 6: "Cool", 9: "Cool"})

dim_class = df[["class_name", "class_category", "class_group"]].drop_duplicates()
dim_class = dim_class.sort_values("class_name").reset_index(drop=True)
dim_class.insert(0, "class_id", dim_class.index + 1)

codes = {"New South Wales": "NSW", "Victoria": "VIC", "Queensland": "QLD", "Western Australia": "WA",
         "South Australia": "SA", "Tasmania": "TAS", "Northern Territory": "NT",
         "Australian Capital Territory": "ACT"}
dim_state = pd.DataFrame({"state_name": sorted(codes)})
dim_state.insert(0, "state_id", dim_state.index + 1)
dim_state["state_code"] = dim_state["state_name"].map(codes)

# ---------- fact tables ----------
# National and state rows go in two different tables, so they can not be added together.
national = df[df["data_item"].isin(national_items)].copy()
national["measure"] = national["data_item"].map(national_items)
fact_national = national.pivot(index=["quarter_end", "class_name"], columns="measure", values="value").reset_index()

state = df[df["data_item"].isin(state_items)].copy()
state["measure"] = state["data_item"].map(state_items)
fact_state = state.pivot(index=["quarter_end", "class_name", "state_name"], columns="measure", values="value").reset_index()

# APRA shows costs as minus numbers. Multiply by -1 (not abs) because a few
# values are really the other way round, for example when old claims are released.
fact_national["claims"] = fact_national["claims"] * -1
fact_national["expense"] = fact_national["expense"] * -1
fact_state["claims"] = fact_state["claims"] * -1

# swap names for ids
fact_national = fact_national.merge(dim_quarter[["quarter_id", "quarter_end"]]).merge(dim_class[["class_id", "class_name"]])
fact_national = fact_national[["quarter_id", "class_id", "revenue", "claims", "expense", "service_result"]]
fact_state = (fact_state.merge(dim_quarter[["quarter_id", "quarter_end"]])
              .merge(dim_class[["class_id", "class_name"]])
              .merge(dim_state[["state_id", "state_name"]]))
fact_state = fact_state[["quarter_id", "class_id", "state_id", "revenue", "claims"]]

fact_national = fact_national.sort_values(["quarter_id", "class_id"]).astype("Int64")
fact_state = fact_state.sort_values(["quarter_id", "class_id", "state_id"]).astype("Int64")

for name, table in {"dim_quarter": dim_quarter, "dim_class": dim_class, "dim_state": dim_state,
                    "fact_national": fact_national, "fact_state": fact_state}.items():
    table.to_csv(CLEAN + name + ".csv", index=False, lineterminator="\n")
    print("saved", name, len(table), "rows")
