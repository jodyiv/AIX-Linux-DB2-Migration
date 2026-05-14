# Converting DB2-Migration-Sizing-Worksheet.csv to Excel

## Quick Methods

### Method 1: Open Directly in Excel (Easiest)

**On Windows:**
1. Right-click `DB2-Migration-Sizing-Worksheet.csv`
2. Select "Open with" → "Microsoft Excel"
3. Excel will automatically parse the CSV
4. Save as Excel format: File → Save As → Choose "Excel Workbook (*.xlsx)"

**On macOS:**
1. Right-click `DB2-Migration-Sizing-Worksheet.csv`
2. Select "Open With" → "Microsoft Excel"
3. Excel will automatically parse the CSV
4. Save as Excel format: File → Save As → Choose "Excel Workbook (.xlsx)"

### Method 2: Import into Excel

**Steps:**
1. Open Microsoft Excel (blank workbook)
2. Go to: Data → Get Data → From File → From Text/CSV
3. Select `DB2-Migration-Sizing-Worksheet.csv`
4. Click "Import"
5. Preview the data and click "Load"
6. Save as: File → Save As → "Excel Workbook (*.xlsx)"

### Method 3: Using LibreOffice Calc (Free Alternative)

**Steps:**
1. Open LibreOffice Calc
2. File → Open → Select `DB2-Migration-Sizing-Worksheet.csv`
3. In the Text Import dialog:
   - Character set: Unicode (UTF-8)
   - Separator: Comma
   - Click OK
4. Save as Excel format: File → Save As → Choose "Microsoft Excel 2007-365 (.xlsx)"

### Method 4: Using Google Sheets (Online)

**Steps:**
1. Go to Google Sheets (sheets.google.com)
2. File → Import → Upload
3. Select `DB2-Migration-Sizing-Worksheet.csv`
4. Choose "Replace spreadsheet" or "Insert new sheet"
5. Click "Import data"
6. To download as Excel: File → Download → Microsoft Excel (.xlsx)

### Method 5: Using Python (Automated)

If you have Python installed with pandas:

```python
import pandas as pd

# Read CSV
df = pd.read_csv('DB2-Migration-Sizing-Worksheet.csv')

# Write to Excel
df.to_excel('DB2-Migration-Sizing-Worksheet.xlsx', index=False, engine='openpyxl')

print("Conversion complete!")
```

Save as `convert_to_excel.py` and run:
```bash
pip install pandas openpyxl
python convert_to_excel.py
```

### Method 6: Using Command Line (macOS/Linux)

If you have `ssconvert` (from Gnumeric):

```bash
# Install ssconvert (if not already installed)
# macOS: brew install gnumeric
# Ubuntu/Debian: sudo apt-get install gnumeric

# Convert
ssconvert DB2-Migration-Sizing-Worksheet.csv DB2-Migration-Sizing-Worksheet.xlsx
```

## Recommended Approach

**For most users**: Use **Method 1** (Open directly in Excel) - it's the simplest and fastest.

**For automation**: Use **Method 5** (Python script) if you need to convert multiple files or automate the process.

## After Conversion

Once you have the Excel file, you can:

1. **Format the worksheet**:
   - Apply cell borders
   - Add colors to section headers
   - Adjust column widths
   - Format numbers (percentages, decimals)

2. **Add formulas** (if not already present):
   - Section 4: Sizing calculations
   - Section 5: Memory calculations
   - Section 9: Cost totals

3. **Create charts**:
   - CPU utilization trends
   - Memory usage patterns
   - Cost breakdown pie chart

4. **Protect cells**:
   - Lock formula cells
   - Allow input only in designated fields

## Troubleshooting

**Problem**: Excel doesn't parse CSV correctly
- **Solution**: Use Method 2 (Import) instead of opening directly
- Ensure delimiter is set to comma

**Problem**: Special characters appear incorrectly
- **Solution**: When importing, set encoding to UTF-8

**Problem**: Numbers treated as text
- **Solution**: After import, select columns and use "Text to Columns" feature

**Problem**: Don't have Excel
- **Solution**: Use LibreOffice Calc (free) or Google Sheets (online, free)

## Excel Enhancement Script

Here's a Python script to create a formatted Excel workbook:

```python
import pandas as pd
from openpyxl import load_workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side

# Read CSV
df = pd.read_csv('DB2-Migration-Sizing-Worksheet.csv')

# Write to Excel
excel_file = 'DB2-Migration-Sizing-Worksheet.xlsx'
df.to_excel(excel_file, index=False, engine='openpyxl')

# Load workbook for formatting
wb = load_workbook(excel_file)
ws = wb.active

# Define styles
header_fill = PatternFill(start_color="366092", end_color="366092", fill_type="solid")
header_font = Font(color="FFFFFF", bold=True, size=12)
section_fill = PatternFill(start_color="D9E1F2", end_color="D9E1F2", fill_type="solid")
section_font = Font(bold=True, size=11)
border = Border(
    left=Side(style='thin'),
    right=Side(style='thin'),
    top=Side(style='thin'),
    bottom=Side(style='thin')
)

# Format header row
for cell in ws[1]:
    cell.fill = header_fill
    cell.font = header_font
    cell.alignment = Alignment(horizontal='center', vertical='center')
    cell.border = border

# Format section headers (rows with "SECTION" in first column)
for row in ws.iter_rows(min_row=2):
    if row[0].value and 'SECTION' in str(row[0].value):
        for cell in row:
            cell.fill = section_fill
            cell.font = section_font
            cell.border = border

# Auto-adjust column widths
for column in ws.columns:
    max_length = 0
    column_letter = column[0].column_letter
    for cell in column:
        try:
            if len(str(cell.value)) > max_length:
                max_length = len(str(cell.value))
        except:
            pass
    adjusted_width = min(max_length + 2, 50)
    ws.column_dimensions[column_letter].width = adjusted_width

# Save formatted workbook
wb.save(excel_file)
print(f"Formatted Excel file created: {excel_file}")
```

Save as `format_excel.py` and run:
```bash
pip install pandas openpyxl
python format_excel.py
```

## Summary

**Quickest method**: Open CSV directly in Excel and save as .xlsx

**Best for sharing**: Convert to .xlsx format for better compatibility

**For automation**: Use Python script for batch conversion or formatting

The CSV file is fully functional and can be used in any spreadsheet application. Converting to Excel format (.xlsx) provides better formatting options and is more widely compatible for sharing with stakeholders.