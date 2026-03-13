# This script reads all JSON files in the specified directory that start 
# with "failed_providers_" and concatenates their contents into a single DataFrame, 
# which is then saved as a CSV file named "failed_providers.csv" in the same directory.


import pandas as pd
import json
import os 

# Update file path
e2e_test_data_path = r"C:\Users\chowe\DevOps\AREA-INSIGHTS-E2E\test_outputs\providers\tested_260306"

df_concat = pd.DataFrame() 

for file in os.listdir(e2e_test_data_path):
    if file.startswith("failed_providers_") and file.endswith(".json"):
        file_path = os.path.join(e2e_test_data_path, file)
        with open(file_path, "r", encoding="utf-8") as f:
            failed_providers = json.load(f)
        
        df = pd.DataFrame(failed_providers)
        df_concat = pd.concat([df_concat, df], ignore_index=True)


# Convert to DataFrame and save as CSV
df_concat.to_csv(os.path.join(e2e_test_data_path, "failed_providers.csv"), index=False)