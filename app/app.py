import csv
import os
import random
import threading
import time
from flask import Flask, jsonify
from prometheus_flask_exporter import PrometheusMetrics
from prometheus_client import Gauge

app = Flask(__name__)
metrics = PrometheusMetrics(app)

sensor_vehicles_gauge = Gauge(
    "traffic_sensor_vehicles_per_hour",
    "Current vehicles per hour per sensor",
    ["sensor_id", "location"],
)

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
CSV_PATH = os.path.join(BASE_DIR, "traffic_data.csv")

traffic_lock = threading.Lock()
traffic_records = []


def calculate_status(vph):
    if vph >= 2000:
        return "Severe Congestion"
    elif vph >= 1500:
        return "High Congestion"
    elif vph >= 900:
        return "Moderate"
    return "Normal"


def load_initial_data():
    global traffic_records
    records = []
    if os.path.exists(CSV_PATH):
        with open(CSV_PATH, "r", encoding="utf-8") as f:
            for row in csv.DictReader(f):
                vph = int(row.get("vehicles_per_hour", 500))
                row["vehicles_per_hour"] = vph
                row["status"] = calculate_status(vph)
                records.append(row)
                sensor_vehicles_gauge.labels(
                    sensor_id=row["sensor_id"], location=row["location"]
                ).set(vph)
    with traffic_lock:
        traffic_records = records


def simulate_live_traffic():
    while True:
        time.sleep(int(os.environ.get("SIMULATION_INTERVAL_SEC", 5)))
        with traffic_lock:
            for row in traffic_records:
                delta = random.randint(-120, 140)
                new_vph = max(150, min(2600, int(row["vehicles_per_hour"]) + delta))
                row["vehicles_per_hour"] = new_vph
                row["status"] = calculate_status(new_vph)
                sensor_vehicles_gauge.labels(
                    sensor_id=row["sensor_id"], location=row["location"]
                ).set(new_vph)


load_initial_data()
sim_thread = threading.Thread(target=simulate_live_traffic, daemon=True)
sim_thread.start()


@app.route("/")
@app.route("/api/traffic")
@app.route("/api/v1/telemetry")
def get_traffic():
    with traffic_lock:
        return jsonify(traffic_records), 200


@app.route("/health")
def health():
    with traffic_lock:
        healthy = len(traffic_records) > 0
    if healthy:
        return jsonify({"status": "healthy", "sensors_loaded": len(traffic_records)}), 200
    return jsonify({"status": "unhealthy", "reason": "no sensor data"}), 503


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
