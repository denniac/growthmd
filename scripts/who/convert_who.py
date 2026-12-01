from __future__ import annotations

import argparse
import json
import math
import re
from pathlib import Path
from typing import Any, cast

from openpyxl import load_workbook


BASE_DIR = Path(__file__).resolve().parent
DOWNLOADS_DIR = BASE_DIR / "downloads"
OUTPUT_FILE = BASE_DIR / "who_standards.min.json"


SOURCES = [
    {
        "indicator": "weightForAge",
        "axis": "day",
        "files": [
            (
                "weight-for-age",
                "wfa-girls-zscore-expanded-tables.xlsx",
                "female",
                "0-60",
            ),
            (
                "weight-for-age",
                "wfa-boys-zscore-expanded-tables.xlsx",
                "male",
                "0-60",
            ),
        ],
    },
    {
        "indicator": "bmiForAge",
        "axis": "day",
        "files": [
            (
                "bmi-for-age",
                "bfa-girls-zscore-expanded-tables.xlsx",
                "female",
                "0-60",
            ),
            (
                "bmi-for-age",
                "bfa-boys-zscore-expanded-tables.xlsx",
                "male",
                "0-60",
            ),
        ],
    },
    {
        "indicator": "lengthHeightForAge",
        "axis": "day",
        "files": [
            (
                "length-height-for-age",
                "lhfa-girls-zscore-expanded-tables.xlsx",
                "female",
                "0-60",
            ),
            (
                "length-height-for-age",
                "lhfa-boys-zscore-expanded-tables.xlsx",
                "male",
                "0-60",
            ),
        ],
    },
    {
        "indicator": "weightForLength",
        "axis": "length",
        "files": [
            (
                "weight-for-length-height",
                "wfl-girls-zscore-expanded-table.xlsx",
                "female",
                "0-24",
            ),
            (
                "weight-for-length-height",
                "wfl-boys-zscore-expanded-table.xlsx",
                "male",
                "0-24",
            ),
        ],
    },
    {
        "indicator": "weightForHeight",
        "axis": "height",
        "files": [
            (
                "weight-for-length-height",
                "wfh-girls-zscore-expanded-tables.xlsx",
                "female",
                "24-60",
            ),
            (
                "weight-for-length-height",
                "wfh-boys-zscore-expanded-tables.xlsx",
                "male",
                "24-60",
            ),
        ],
    },
    {
        "indicator": "headCircumferenceForAge",
        "axis": "day",
        "files": [
            (
                "head-circumference-for-age",
                "hcfa-girls-zscore-expanded-tables.xlsx",
                "female",
                "0-60",
            ),
            (
                "head-circumference-for-age",
                "hcfa-boys-zscore-expanded-tables.xlsx",
                "male",
                "0-60",
            ),
        ],
    },
    {
        "indicator": "armCircumferenceForAge",
        "axis": "day",
        "files": [
            (
                "arm-circumference-for-age",
                "acfa-girls-zscore-expanded-tables.xlsx",
                "female",
                "3-60",
            ),
            (
                "arm-circumference-for-age",
                "acfa-boys-zscore-expanded-tables.xlsx",
                "male",
                "3-60",
            ),
        ],
    },
    {
        "indicator": "tricepsSkinfoldForAge",
        "axis": "day",
        "files": [
            (
                "triceps-skinfold-for-age",
                "tsfa-girls-zscore-expanded-tables.xlsx",
                "female",
                "3-60",
            ),
            (
                "triceps-skinfold-for-age",
                "tsfa-boys-zscore-expanded-tables.xlsx",
                "male",
                "3-60",
            ),
        ],
    },
    {
        "indicator": "subscapularSkinfoldForAge",
        "axis": "day",
        "files": [
            (
                "subscapular-skinfold-for-age",
                "ssfa-girls-zscore-expanded-table.xlsx",
                "female",
                "3-60",
            ),
            (
                "subscapular-skinfold-for-age",
                "ssfa-boys-zscore-expanded-table.xlsx",
                "male",
                "3-60",
            ),
        ],
    },
]


# Expected published WHO Expanded table specifications for integrity validation.
EXPECTED_SPECS: dict[str, dict[str, Any]] = {
    "weightForAge": {
        "axis": "day",
        "min": 0.0,
        "max": 1856.0,
        "step": 1.0,
        "count": 1857,
        "restricted": True,
    },
    "lengthHeightForAge": {
        "axis": "day",
        "min": 0.0,
        "max": 1856.0,
        "step": 1.0,
        "count": 1857,
        "restricted": False,
    },
    "bmiForAge": {
        "axis": "day",
        "min": 0.0,
        "max": 1856.0,
        "step": 1.0,
        "count": 1857,
        "restricted": True,
    },
    "headCircumferenceForAge": {
        "axis": "day",
        "min": 0.0,
        "max": 1856.0,
        "step": 1.0,
        "count": 1857,
        "restricted": False,
    },
    "armCircumferenceForAge": {
        "axis": "day",
        "min": 91.0,
        "max": 1856.0,
        "step": 1.0,
        "count": 1766,
        "restricted": True,
    },
    "tricepsSkinfoldForAge": {
        "axis": "day",
        "min": 91.0,
        "max": 1856.0,
        "step": 1.0,
        "count": 1766,
        "restricted": True,
    },
    "subscapularSkinfoldForAge": {
        "axis": "day",
        "min": 91.0,
        "max": 1856.0,
        "step": 1.0,
        "count": 1766,
        "restricted": True,
    },
    "weightForLength": {
        "axis": "length",
        "min": 45.0,
        "max": 110.0,
        "step": 0.1,
        "count": 651,
        "restricted": True,
    },
    "weightForHeight": {
        "axis": "height",
        "min": 65.0,
        "max": 120.0,
        "step": 0.1,
        "count": 551,
        "restricted": True,
    },
}


def normalize_header(value: Any) -> str:
    if value is None:
        return ""

    return str(value).strip().lower()


def find_header_row(
    worksheet,
    axis: str,
) -> tuple[int, dict[str, int]]:
    required_columns = {
        axis,
        "l",
        "m",
        "s",
    }

    for row_index, row in enumerate(
        worksheet.iter_rows(values_only=True),
        start=1,
    ):
        columns = {
            normalize_header(value): column_index
            for column_index, value in enumerate(row, start=1)
            if value is not None
        }

        if required_columns.issubset(columns.keys()):
            return row_index, columns

    raise ValueError(
        f"Could not find columns {sorted(required_columns)} "
        f"in worksheet '{worksheet.title}'."
    )


def select_data_worksheet(
    workbook,
    axis: str,
):
    for worksheet in workbook.worksheets:
        try:
            find_header_row(
                worksheet,
                axis,
            )
            return worksheet
        except ValueError:
            continue

    raise ValueError(
        "Could not find a worksheet containing "
        f"{axis}/L/M/S. "
        f"Available sheets: {workbook.sheetnames}"
    )


def convert_number(value: Any) -> float | int:
    if value is None:
        raise ValueError(
            "Unexpected empty numeric value."
        )

    number = round(float(value), 6)

    if number.is_integer():
        return int(number)

    return number


def read_lms_file(
    file_path: Path,
    axis: str,
) -> list[dict[str, float | int]]:
    if not file_path.exists():
        raise FileNotFoundError(
            "WHO source file does not exist:\n"
            f"{file_path}"
        )

    print(f"Reading: {file_path}")

    workbook = load_workbook(
        filename=file_path,
        read_only=True,
        data_only=True,
    )

    try:
        worksheet = select_data_worksheet(
            workbook,
            axis,
        )

        header_row, columns = find_header_row(
            worksheet,
            axis,
        )

        axis_column = columns[axis]
        l_column = columns["l"]
        m_column = columns["m"]
        s_column = columns["s"]

        rows: list[dict[str, float | int]] = []
        seen_axis_values: set[float | int] = set()

        for row_number, row in enumerate(
            worksheet.iter_rows(
                min_row=header_row + 1,
                values_only=True,
            ),
            start=header_row + 1,
        ):
            axis_value = row[axis_column - 1]
            l_value = row[l_column - 1]
            m_value = row[m_column - 1]
            s_value = row[s_column - 1]

            values = (
                axis_value,
                l_value,
                m_value,
                s_value,
            )

            # Completely empty row.
            if all(
                value is None
                for value in values
            ):
                continue

            # Partially populated row.
            if any(
                value is None
                for value in values
            ):
                raise ValueError(
                    "Incomplete LMS row found:\n"
                    f"file: {file_path}\n"
                    f"sheet: {worksheet.title}\n"
                    f"row: {row_number}\n"
                    f"values: {values}"
                )

            normalized_axis = convert_number(
                axis_value
            )

            if normalized_axis in seen_axis_values:
                raise ValueError(
                    "Duplicate axis value found inside "
                    "the same WHO source file:\n"
                    f"file: {file_path}\n"
                    f"{axis}: {normalized_axis}\n"
                    f"row: {row_number}"
                )

            seen_axis_values.add(
                normalized_axis
            )

            rows.append(
                {
                    axis: normalized_axis,
                    "l": float(cast(Any, l_value)),
                    "m": float(cast(Any, m_value)),
                    "s": float(cast(Any, s_value)),
                }
            )

        if not rows:
            raise ValueError(
                f"No LMS data found in:\n{file_path}"
            )

        return rows

    finally:
        workbook.close()


def parse_range(
    range_name: str,
) -> tuple[float, float]:
    match = re.fullmatch(
        r"(\d+(?:\.\d+)?)-(\d+(?:\.\d+)?)",
        range_name,
    )

    if not match:
        raise ValueError(
            f"Invalid range format: '{range_name}'. "
            "Expected format such as '0-60' or '3-60'."
        )

    start = float(match.group(1))
    end = float(match.group(2))

    if start > end:
        raise ValueError(
            f"Invalid range: '{range_name}'. "
            "Start cannot be greater than end."
        )

    return start, end


def validate_sorted_rows(
    rows: list[dict],
    axis: str,
    file_path: Path,
) -> None:
    previous = None

    for row in rows:
        current = float(row[axis])

        if previous is not None and current <= previous:
            raise ValueError(
                "WHO axis values are not strictly increasing:\n"
                f"file: {file_path}\n"
                f"axis: {axis}\n"
                f"previous: {previous}\n"
                f"current: {current}"
            )

        previous = current


def build_range_data(
    rows: list[dict],
    axis: str,
) -> list[dict]:
    return sorted(
        rows,
        key=lambda row: float(
            row[axis]
        ),
    )


def convert_indicator(
    indicator: str,
    axis: str,
    files: list[
        tuple[str, str, str, str]
    ],
) -> dict[str, dict[str, list[dict]]]:
    result: dict[
        str,
        dict[str, list[dict]],
    ] = {}

    for (
        directory,
        filename,
        sex,
        range_name,
    ) in files:
        file_path = (
            DOWNLOADS_DIR
            / directory
            / filename
        )

        rows = read_lms_file(
            file_path,
            axis,
        )

        validate_sorted_rows(
            rows,
            axis,
            file_path,
        )

        sex_data = result.setdefault(
            sex,
            {},
        )

        if range_name in sex_data:
            raise ValueError(
                "Duplicate WHO range configured:\n"
                f"indicator: {indicator}\n"
                f"sex: {sex}\n"
                f"range: {range_name}\n"
                f"file: {file_path}"
            )

        sex_data[range_name] = build_range_data(
            rows,
            axis,
        )

        print(
            f"  {sex}: "
            f"{range_name} -> "
            f"{len(rows)} rows"
        )

    return result


def validate_standards(data: dict[str, Any]) -> None:
    """
    Integrity validator (W11) for the generated WHO JSON asset.

    Fails loudly if any indicator, sex, axis position, or LMS parameter is
    missing, non-finite, non-positive (M/S), out of Box-Cox SD3 domain, or
    deviates from the expected WHO Expanded step/coverage.
    """
    expected_indicators = set(EXPECTED_SPECS.keys())
    actual_indicators = set(data.keys())

    if actual_indicators != expected_indicators:
        raise ValueError(
            "WHO indicator set mismatch.\n"
            f"Expected: {sorted(expected_indicators)}\n"
            f"Actual:   {sorted(actual_indicators)}"
        )

    for indicator, spec in EXPECTED_SPECS.items():
        indicator_data = data[indicator]
        if not isinstance(indicator_data, dict):
            raise ValueError(f"Indicator '{indicator}' must be an object.")

        if set(indicator_data.keys()) != {"female", "male"}:
            raise ValueError(
                f"Indicator '{indicator}' must contain exactly 'female' and 'male'; "
                f"got {sorted(indicator_data.keys())}"
            )

        axis = spec["axis"]
        expected_min = spec["min"]
        expected_max = spec["max"]
        expected_step = spec["step"]
        expected_count = spec["count"]
        restricted = spec["restricted"]

        for sex in ("female", "male"):
            sex_data = indicator_data[sex]
            if not isinstance(sex_data, dict) or not sex_data:
                raise ValueError(
                    f"Indicator '{indicator}' for sex '{sex}' has no range tables."
                )

            combined: list[dict[str, Any]] = []
            for range_name, group in sex_data.items():
                if not isinstance(group, list) or not group:
                    raise ValueError(
                        f"Empty or invalid group '{range_name}' in {indicator}/{sex}."
                    )
                combined.extend(group)

            combined.sort(key=lambda row: float(row[axis]))

            if len(combined) != expected_count:
                raise ValueError(
                    f"Row count mismatch for {indicator}/{sex}: "
                    f"expected {expected_count}, got {len(combined)}."
                )

            previous_pos: float | None = None
            for index, row in enumerate(combined):
                if axis not in row or "l" not in row or "m" not in row or "s" not in row:
                    raise ValueError(
                        f"Missing required field in {indicator}/{sex} row {index}: {row}"
                    )

                pos = float(row[axis])
                l_val = float(row["l"])
                m_val = float(row["m"])
                s_val = float(row["s"])

                for name, value in (
                    (axis, pos),
                    ("l", l_val),
                    ("m", m_val),
                    ("s", s_val),
                ):
                    if not math.isfinite(value):
                        raise ValueError(
                            f"Non-finite '{name}' in {indicator}/{sex} at {axis}={pos}."
                        )

                if m_val <= 0 or s_val <= 0:
                    raise ValueError(
                        f"Non-positive M/S in {indicator}/{sex} at {axis}={pos}: "
                        f"m={m_val}, s={s_val}"
                    )

                if restricted and l_val != 0:
                    if 1 + 3 * l_val * s_val <= 0 or 1 - 3 * l_val * s_val <= 0:
                        raise ValueError(
                            f"SD3 transformation leaves real domain in {indicator}/{sex} "
                            f"at {axis}={pos}: l={l_val}, s={s_val}"
                        )

                if previous_pos is not None:
                    diff = pos - previous_pos
                    if diff <= 0:
                        raise ValueError(
                            f"Non-increasing axis in {indicator}/{sex}: "
                            f"{previous_pos} -> {pos}"
                        )
                    if not math.isclose(diff, expected_step, abs_tol=1e-6):
                        raise ValueError(
                            f"Axis gap/step mismatch in {indicator}/{sex}: "
                            f"{previous_pos} -> {pos} (expected step {expected_step})"
                        )

                previous_pos = pos

            actual_min = float(combined[0][axis])
            actual_max = float(combined[-1][axis])
            if not math.isclose(actual_min, expected_min, abs_tol=1e-6):
                raise ValueError(
                    f"Min axis mismatch in {indicator}/{sex}: "
                    f"expected {expected_min}, got {actual_min}"
                )
            if not math.isclose(actual_max, expected_max, abs_tol=1e-6):
                raise ValueError(
                    f"Max axis mismatch in {indicator}/{sex}: "
                    f"expected {expected_max}, got {actual_max}"
                )

    print("Integrity validation passed for all 9 WHO indicators x 2 sexes.")


def convert_all() -> dict:
    result: dict = {}

    for source in SOURCES:
        indicator = source["indicator"]
        axis = source["axis"]
        files = source["files"]

        print()
        print("=" * 60)
        print(indicator)
        print(f"Axis: {axis}")
        print("=" * 60)

        result[indicator] = convert_indicator(
            indicator=indicator,
            axis=axis,
            files=files,
        )

    return result


def write_json(
    data: dict,
) -> None:
    OUTPUT_FILE.parent.mkdir(
        parents=True,
        exist_ok=True,
    )

    with OUTPUT_FILE.open("w", encoding="utf-8") as file:
        json.dump(
            data,
            file,
            ensure_ascii=False,
            separators=(",", ":"),
        )

    print()
    print("=" * 60)
    print(f"Generated: {OUTPUT_FILE}")
    print("=" * 60)


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Convert and validate WHO Child Growth Standards."
    )
    parser.add_argument(
        "--validate",
        type=Path,
        default=None,
        help="Validate an existing who_standards.min.json file without converting.",
    )
    args = parser.parse_args()

    if args.validate is not None:
        with args.validate.open("r", encoding="utf-8") as file:
            data = json.load(file)
        validate_standards(data)
        return

    print()
    print("=" * 60)
    print("WHO Child Growth Standards Converter")
    print("=" * 60)

    data = convert_all()
    validate_standards(data)
    write_json(data)

    print()
    print("Conversion completed successfully.")


if __name__ == "__main__":
    main()
