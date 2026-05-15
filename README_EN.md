# Datasheet Reader Skill

An intelligent IC datasheet and circuit schematic reading skill designed for Claude Code. It parses PDF datasheets and schematics to accurately answer technical questions about electrical characteristics, timing parameters, pinouts, register maps, firmware interfaces, and more.

## Features

- **Smart Document Routing** — Automatically identifies relevant documents and cross-references multiple PDFs to find answers
- **TOC Navigation** — Parses table of contents structure for precise section targeting without full-document scanning
- **Multimodal Analysis** — Exports timing diagrams, block diagrams, and pin diagrams as images for visual interpretation
- **Table Extraction** — Structured extraction of electrical parameter tables and register bit-field tables
- **Citation Tracing** — Every piece of information includes source PDF, section, and page number for traceability
- **Context Caching** — Generates `_context.md` cache files after first parse for instant subsequent queries
- **Pipeline Interface** — Supports JSON output format for integration with other agents or workflows

## Project Structure

```
datasheet_skill_design/
├── skills/datasheet_reader/
│   ├── SKILL.md                 # Skill definition (triggers, workflow, output spec)
│   ├── references/
│   │   └── workflow_guide.md    # Internal workflow detailed reference
│   └── scripts/                 # Python script toolkit
│       ├── setup_env.py         # Environment setup (venv + PyMuPDF)
│       ├── generate_context.py  # Generate context cache (TOC + first pages)
│       ├── parse_toc.py         # Parse PDF bookmarks/TOC
│       ├── extract_pages.py     # Extract text from page ranges
│       ├── extract_tables.py    # Extract tables as Markdown
│       └── export_page_images.py# Export pages as PNG images
├── datasheet/                   # Sample datasheets
│   ├── rm0433-...pdf            # STM32H750 Reference Manual (3019 pages)
│   ├── ST-STM32H750VB_2.pdf     # STM32H750 Datasheet (337 pages)
│   ├── um2217-...pdf            # STM32H7 HAL Driver Manual (4020 pages)
│   ├── pm0253-...pdf            # Cortex-M7 Programming Manual (254 pages)
│   ├── UART_spec.pdf            # UART16550 IP Specification (20 pages)
│   ├── datasheet_index.md       # Document navigation index
│   └── *_context.md             # Context cache for each PDF
├── Schdoc/                      # Sample schematics
│   └── STM32H7xx SchDoc V11.pdf
├── test/                        # Test suite (Groups A-M)
└── .gitignore
```

## Getting Started

### Environment Setup

```bash
python skills/datasheet_reader/scripts/setup_env.py
```

This creates a `.venv/` at the project root and installs PyMuPDF.

### Initialize Documents

Place PDFs in the `datasheet/` directory, then initialize to generate context caches:

```
@datasheet_reader(action:"init", pdf:"datasheet/your_chip.pdf")
```

Or batch initialize all PDFs:

```
@datasheet_reader(action:"init_all")
```

### Query Examples

```
@datasheet_reader(action:"query", pdf:"datasheet/ST-STM32H750VB_2.pdf", question:"ADC max sampling rate")
```

## Test Suite

The project includes 13 test groups covering all skill dimensions:

| Group | Focus | Description |
|-------|-------|-------------|
| A | Citation Accuracy | Verifies source page, section, and table row references |
| B | Cross-Doc Routing | Multi-document coordination (e.g., RM + HAL manual) |
| C | Schematic Mode | Multimodal visual interpretation of circuit diagrams |
| D | Edge Cases | No TOC, scanned PDFs, oversized tables |
| E | Pipeline Mode | JSON output structure validation |
| F | Deep Locate | Precise section targeting for complex queries (SDMMC DMA, I2C timing, HAL TIM PWM) |
| G | Multimodal Figures | Power domain diagrams, clock trees, HRTIM block diagrams |
| H | Comparison | Side-by-side parameter/solution comparisons |
| I | Interface Contract | Skill interface specification completeness |
| J | Code Generation | C code and Verilog HDL generation from datasheets |
| K | Summary Mode | Structured chapter/peripheral summaries |
| L | Complex Format | Complex tables, nested lists rendering |
| M | Multi-Source | Questions requiring synthesis across multiple documents |

## Dependencies

- Python 3.8+
- [PyMuPDF](https://pymupdf.readthedocs.io/) (fitz) >= 1.24.0
- Claude Code (for skill workflow execution and multimodal analysis)

## License

Skill code and scripts in this project are open source. Sample PDF datasheets are copyrighted by their respective owners (STMicroelectronics, OpenCores) and included for learning and testing purposes only.
