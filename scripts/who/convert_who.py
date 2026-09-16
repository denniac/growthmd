from __future__ import annotations

import json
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
        "axis": "month",
        "files": [
            (
                "weight-for-age",
                "wfa_girls_0-to-5-years_zscores.xlsx",
                "female",
                "0-60",
            ),
            (
                "weight-for-age",
                "wfa_boys_0-to-5-years_zscores.xlsx",
                "male",
                "0-60",
            ),
        ],
    },
    {
        "indicator": "bmiForAge",
        "axis": "month",
        "files": [
            (
                "bmi-for-age",
                "bmi_girls_0-to-2-years_zscores.xlsx",
                "female",
                "0-24",
            ),
            (
                "bmi-for-age",
                "bmi_girls_2-to-5-years_zscores.xlsx",
                "female",
                "24-60",
            ),
            (
                "bmi-for-age",
                "bmi_boys_0-to-2-years_zcores.xlsx",
                "male",
                "0-24",
            ),
            (
                "bmi-for-age",
                "bmi_boys_2-to-5-years_zscores.xlsx",
                "male",
                "24-60",
            ),
        ],
    },
    {
        "indicator": "lengthHeightForAge",
        "axis": "month",
        "files": [
            (
                "length-height-for-age",
                "lhfa_girls_0-to-2-years_zscores.xlsx",
                "female",
                "0-24",
            ),
            (
                "length-height-for-age",
                "lhfa_girls_2-to-5-years_zscores.xlsx",
                "female",
                "24-60",
            ),
            (
                "length-height-for-age",
                "lhfa_boys_0-to-2-years_zscores.xlsx",
                "male",
                "0-24",
            ),
            (
                "length-height-for-age",
                "lhfa_boys_2-to-5-years_zscores.xlsx",
                "male",
                "24-60",
            ),
        ],
    },
    {
        "indicator": "weightForLength",
        "axis": "length",
        "files": [
            (
                "weight-for-length-height",
                "wfl_girls_0-to-2-years_zscores.xlsx",
                "female",
                "0-24",
            ),
            (
                "weight-for-length-height",
                "wfl_boys_0-to-2-years_zscores.xlsx",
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
                "wfh_girls_2-to-5-years_zscores.xlsx",
                "female",
                "24-60",
            ),
            (
                "weight-for-length-height",
                "wfh_boys_2-to-5-years_zscores.xlsx",
                "male",
                "24-60",
            ),
        ],
    },
    {
        "indicator": "headCircumferenceForAge",
        "axis": "month",
        "files": [
            (
                "head-circumference-for-age",
                "hcfa-girls-0-5-zscores.xlsx",
                "female",
                "0-60",
            ),
            (
                "head-circumference-for-age",
                "hcfa-boys-0-5-zscores.xlsx",
                "male",
                "0-60",
            ),
        ],
    },
    {
        "indicator": "armCircumferenceForAge",
        "axis": "month",
        "files": [
            (
                "arm-circumference-for-age",
                "acfa-girls-3-5-zscores.xlsx",
                "female",
                "36-60",
            ),
            (
                "arm-circumference-for-age",
                "acfa-boys-3-5-zscores.xlsx",
                "male",
                "36-60",
            ),
        ],
    },
    {
        "indicator": "tricepsSkinfoldForAge",
        "axis": "month",
        "files": [
            (
                "triceps-skinfold-for-age",
                "tsfa-girls-3-5-zscores.xlsx",
                "female",
                "36-60",
            ),
            (
                "triceps-skinfold-for-age",
                "tsfa-boys-3-5-zscores.xlsx",
                "male",
                "36-60",
            ),
        ],
    },
    {
        "indicator": "subscapularSkinfoldForAge",
        "axis": "month",
        "files": [
            (
                "subscapular-skinfold-for-age",
                "ssfa-girls-3-5-zscores.xlsx",
                "female",
                "36-60",
            ),
            (
                "subscapular-skinfold-for-age",
                "ssfa-boys-3-5-zscores.xlsx",
                "male",
                "36-60",
            ),
        ],
    },
]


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

    number = float(value)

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
            "Expected format such as '0-24' or '24-60'."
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
    print()
    print("=" * 60)
    print("WHO Child Growth Standards Converter")
    print("=" * 60)

    data = convert_all()

    write_json(data)

    print()
    print("Conversion completed successfully.")


if __name__ == "__main__":
    main()
