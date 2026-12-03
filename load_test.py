import concurrent.futures
import time
import urllib.request

TARGET_URL = "http://localhost/api/traffic"
TOTAL_REQUESTS = 100
CONCURRENCY = 10


def send_request(i):
    try:
        with urllib.request.urlopen(TARGET_URL, timeout=5) as resp:
            return resp.status
    except Exception as e:
        return str(e)


if __name__ == "__main__":
    start = time.time()
    with concurrent.futures.ThreadPoolExecutor(max_workers=CONCURRENCY) as executor:
        results = list(executor.map(send_request, range(TOTAL_REQUESTS)))
    duration = time.time() - start
    success = sum(1 for r in results if r == 200)
    print(f"Completed {TOTAL_REQUESTS} requests in {duration:.2f}s | 200 OK: {success}")