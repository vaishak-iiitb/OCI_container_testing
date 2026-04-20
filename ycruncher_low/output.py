import glob
import datetime
import os
import sys
import csv

RESULT_PATH = "results/*.txt"

SEARCH_STRINGS = {
    "comp_time": "Total Computation Time:",
    "wall_time": "Start-to-End Wall Time:",
    "cpu_util": "CPU Utilization:",
    "mc_eff": "Multi-core Efficiency:"
}


def extract_values(file_path):
    """Extract metrics from a single result file."""
    values = {
        "ComputationTime": None,
        "WallTime": None,
        "CPUUtil": None,
        "CPUUtilKOverhead": None,
        "MultiCoreEff": None,
        "MultiCoreEffKOverhead": None
    }

    with open(file_path, "r") as f:
        for line in f:
            if SEARCH_STRINGS["comp_time"] in line:
                parts = line.split()
                values["ComputationTime"] = float(parts[3])

            elif SEARCH_STRINGS["wall_time"] in line:
                parts = line.split()
                values["WallTime"] = float(parts[3])

            elif SEARCH_STRINGS["cpu_util"] in line:
                parts = line.split()
                values["CPUUtil"] = float(parts[2])
                values["CPUUtilKOverhead"] = float(parts[5])

            elif SEARCH_STRINGS["mc_eff"] in line:
                parts = line.split()
                values["MultiCoreEff"] = float(parts[2])
                values["MultiCoreEffKOverhead"] = float(parts[5])

    return values


def generate_output_filename():
    """Generate a unique CSV filename."""
    date_str = datetime.datetime.now().strftime("%d-%m-%Y_%H-%M-%S")

    base = (
        os.getcwd()
        + f"/results/YCruncherRun_{date_str}_{sys.argv[0]}_{sys.argv[1]}"
    )

    name = base + ".csv"
    counter = 1

    while os.path.isfile(name):
        name = f"{base}({counter}).csv"
        counter += 1

    return name


def compute_means(rows):
    """Compute column means."""
    cols = list(zip(*rows))
    means = []

    for col in cols[1:]:  # skip TestNum
        nums = [v for v in col if v is not None]
        means.append(round(sum(nums) / len(nums), 3) if nums else None)

    return [0] + means


def main():
    csv_files = glob.glob(RESULT_PATH)

    print("The result files being merged are:\n")
    print("\n".join(csv_files))

    columns = [
        "TestNum",
        "ComputationTime",
        "WallTime",
        "CPUUtil",
        "CPUUtilKOverhead",
        "MultiCoreEff",
        "MultiCoreEffKOverhead"
    ]

    rows = []
    test_num = 1

    for file in csv_files:
        values = extract_values(file)

        row = [
            test_num,
            values["ComputationTime"],
            values["WallTime"],
            values["CPUUtil"],
            values["CPUUtilKOverhead"],
            values["MultiCoreEff"],
            values["MultiCoreEffKOverhead"]
        ]

        rows.append(row)
        test_num += 1

    total_row = compute_means(rows)
    rows.append(total_row)

    output_file = generate_output_filename()

    with open(output_file, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(columns)
        writer.writerows(rows)

    print(f"\nCSV written to: {output_file}")


if __name__ == "__main__":
    main()