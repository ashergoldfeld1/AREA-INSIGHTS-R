# -*- coding: utf-8 -*-
"""
Check the status of Area Insights staging daily update, DCS web scrape update
and pupil attendance fortnightly update. Then sends a Teams webhook if any has failed.

Data sources:
    All from area_insights_staging database:
    - _auto_audit_log
    - _dcs_audit_log
    - _attendance_logs
    
Returns:
    A webhook to the area insights team channel notifying if any process failed.
""" 


import pandas as pd
from datetime import datetime
import os
import sys
sys.path.append(os.path.dirname(os.path.dirname(__file__)))
from helper_functions import get_ai_staging_engine, send_teams_webhook


# setting proxies so this can be run from VMs
proxies = { 
            "http"  : "http://proxy:8080", 
            "https" : "http://proxy:8080"
            }

# get the AI staging database engine
engine = get_ai_staging_engine()

# set variables
def main():
    
    run_time = pd.Timestamp.now()
    expected_run_time = run_time.normalize() + pd.Timedelta(hours=8, minutes=50)  # expected to be started by 8.50am each day
    today = pd.Timestamp.today().normalize()
    send_failure=[] # if any failure occurs this becomes 1 and then sends an error message to teams


    # Try the connection to AI staging - if it doesnt work then doesnt do anything else
    try:
        with engine.connect() as connection:
            print("Connection to area insights staging database using Windows Authentication successful!")

        # Get the last run from the auto audit log
        auto_log = pd.read_sql_table('_auto_audit_log', con=engine).sort_values('StartTime', ascending=False)  
        last_run = auto_log['StartTime'].iloc[0]

        # Get todays auto_audit_log log
        today_log = auto_log[auto_log["StartTime"] >= today]
        
        # Get DCS auto audit log
        dcs_audit_log = pd.read_sql_table('_dcs_audit_log', con=engine).sort_values('date', ascending=False)  
        dcs_latest_log_date = dcs_audit_log['date'].iloc[0].normalize()
        dcs_latest_log = dcs_audit_log[dcs_audit_log['date'] >= dcs_latest_log_date]

        # Get attendance audit log
        attendance_log =  pd.read_sql_table('_attendance_logs', con=engine).sort_values('date', ascending=False) 
        attendance_latest_log_date = attendance_log['date'].iloc[0].normalize()
        attendance_latest_log = attendance_log[
            (attendance_log['date'] >= attendance_latest_log_date) & 
            (attendance_log['data_name'] == 'weekly_data')
            ]
        
        # checks for auto_audit_log, if the last run was successful and on time
        if last_run < expected_run_time:
            print("The last daily update did not start on time - sending failure message to Teams")
            failure_string = "The last daily update did not start on time"
            send_failure = 1
        elif 'Success' not in today_log['Status'].values:
            print("The last daily update did not complete successfully - sending failure message to Teams")
            failure_string = "The last daily update did not complete successfully"
            send_failure = 1 
        elif 'Warning' in today_log['Status'].values:
            print("The last daily completed successfully but warnings present, notify teams")
            failure_string = "Daily update completed with warnings"
            send_failure = 1 
        else:
            print("Area Insights staging daily update completed successfully")
            send_failure = 0
        
        if send_failure:
            send_teams_webhook(failure_string)
        
        # checks for DCS audit log
        if dcs_latest_log_date + pd.Timedelta(days = 7) <= today:
            print('DCS webscrape has not run in the last 7 days')
            failure_string = "DCS webscrape has not ran in over a week"
            send_failure = 1
        elif 'Failure' in dcs_latest_log['class'].values:
            print('Failure occured during DCS webscrape')
            failure_string = "Failure occured during DCS webscrape"
            send_failure = 1
        else:
            print('DCS is up to date')
            send_failure = 0
                
        if send_failure:
            send_teams_webhook(failure_string)
            
        # Checks for attendance logs
        if attendance_latest_log_date + pd.Timedelta(days = 14) <= today:
            print('Attendance data update has not ran in the last 2 weeks')
            failure_string = "Attendance data update has not ran in over two weeks"
            send_failure = 1 
        elif 'Success' not in attendance_latest_log['outcome']:
            print("The last attendance data did not complete successfully - sending failure message to Teams")
            failure_string = "The last attendance data update did not complete successfully"
            send_failure = 1 
        else:
            print('pupil attendance data is up to date')
            send_failure = 0
            
        if send_failure:
            send_teams_webhook(failure_string)
            
    except Exception as e:
        print(f"Connection to area insights staging failed: {e}")
        failure_string = f"Connection to area insights staging failed: {e}"
        send_teams_webhook(failure_string)

if __name__ == '__main__':
    main()
    