import csv
import datetime
import glob
import os
import sys


def col_means(rows):
    if not rows:
        return []
    result = ["AVG"]
    for c in range(1, len(rows[0])):
        vals = [r[c] for r in rows if isinstance(r[c], (int, float))]
        result.append(round(sum(vals) / len(vals), 3) if vals else None)
    return result


def unique_path(base):
    name = base + ".csv"
    counter = 1
    while os.path.isfile(name):
        name = f"{base}({counter}).csv"
        counter += 1
    return name


def main():
    numIterations = sys.argv[1]
    runtime = sys.argv[2]

    columns = [
        "TestNum", "TestType", "TotalTime(s)", "NumEvents", "MetricValue",
        "MinRespTime(ms)", "AvgRespTime(ms)", "MaxRespTime(ms)", "95RespTime(ms)",
        "ThreadFairEvt", "ThreadFairStddev", "EvtExecAvg", "EvtExecStddev"
    ]

    rows = []
    files = glob.glob("results/*.prof")

    for i, path in enumerate(files, start=1):
        test_type = "CPU" if "CPU_" in path else "MEMORY"

        v = [None] * 11

        with open(path) as f:
            for line in f:
                if "total time:" in line:
                    v[0] = float(line.split()[2][:-1])
                elif "total number of events:" in line:
                    v[1] = float(line.split()[4])
                elif test_type == "CPU" and "events per second:" in line:
                    v[2] = float(line.split()[3])
                elif test_type == "MEMORY" and "MiB transferred" in line:
                    v[2] = float(line.split()[0])
                elif "min:" in line:
                    v[3] = float(line.split()[1][:-2])
                elif "avg:" in line:
                    v[4] = float(line.split()[1][:-2])
                elif "max:" in line:
                    v[5] = float(line.split()[1][:-2])
                elif "95th percentile:" in line:
                    v[6] = float(line.split()[2])
                elif "events (avg/stddev):" in line:
                    parts = line.split()[2].split("/")
                    v[7], v[8] = float(parts[0]), float(parts[1])
                elif "execution time (avg/stddev):" in line:
                    parts = line.split()[3].split("/")
                    v[9], v[10] = float(parts[0]), float(parts[1])

        rows.append([i, test_type] + v)

    # Add averages
    rows.append(col_means(rows))

    date_str = datetime.datetime.now().strftime("%d-%m-%Y_%H-%M-%S")
    base = os.getcwd() + f"/results/SysbenchRun_{date_str}_{runtime}_{numIterations}"
    out = unique_path(base)

    with open(out, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(columns)
        writer.writerows(rows)


if __name__ == "__main__":
    main()