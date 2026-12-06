# SPI Master with Two Slaves on the Basys-3 FPGA

A small Serial Peripheral Interface (SPI) system written in Verilog: one Master, two Slaves, a 4-bit word each way, and a slow 1 Hz clock so you can actually watch the bits move on the board's LEDs.

We built this as our term project for **EC2L103 – Digital Electronic Circuits** at IIT Bhubaneswar. The full write-up is in `DEC_PROJECT_REPORT.docx`; this README covers what you need to build it, run it and understand what you're seeing.

**Team:** Vaibhav Katta (25EC01049) and Maddela Sai Saketh Reddy (25EC01020)
**Course instructor:** Dr. Srinivas Boppu, Department of Electronics and Communication Engineering

---

## What it does

When you press the start button, the Master:

1. picks one of the two Slaves (using a switch) by pulling that Slave's chip-select low,
2. sends a 4-bit word to it over MOSI, and
3. reads a 4-bit response back from it over MISO, at the same time.

Both ends shift data out and in simultaneously, which is how SPI works. By the end of a transfer, the Master holds the Slave's response and the Slave holds what the Master sent. Both results show up on the board's LEDs.

The Slaves aren't real sensors. Their "response" is just a 4-bit value you dial in on the slide switches, which makes the design easy to test: set the inputs, run a transfer, and check that each side received what the other one sent.

## How it's wired

```
                        ┌──────────────────────────────────────────┐
                        │                 SPI_top                  │
                        │                                          │
 start (BTNU) ─► edge ──┼─► start_pulse                            │
 slave_select (SW5) ────┼──►┐                    ┌─── cs0 ──► ┌──────────┐
 in[3:0]  (Master TX) ──┼──►│   ┌────────┐       │            │ Slave 1  │◄── in[7:4]
                        │   └──►│ Master │── sclk ┼──────────►│          │──► out[7:4]
 out[3:0] (Master RX) ◄─┼───────│        │── mosi ┼──────────►└──────────┘
 busy (LD6)           ◄─┼───────│        │        │            ┌──────────┐
                        │   ┌──►│        │── cs1 ─┼──────────►│ Slave 2  │◄── in[11:8]
                        │   │   └────────┘        │            │          │──► out[11:8]
                        │   │                     └──────────►└──────────┘
                        │   └──────────── miso (shared) ◄── both Slaves
                        └──────────────────────────────────────────┘
```

`sclk` and `mosi` go to both Slaves. Each Slave has its own active-low chip-select. `miso` is a single shared line: a Slave only drives it while its chip-select is low, and otherwise leaves it in high-impedance (`1'bz`) so the two Slaves don't fight over it.

## Repository contents

```
.
├── SPI_top.v              Top module: wires Master + 2 Slaves, handles the start button and I/O
├── master.v               SPI Master (clock generation, shift registers, chip-select control)
├── slave.v                SPI Slave (edge detection, shift registers, tri-state MISO)
├── Basys-3-Master.xdc     Pin constraints for the Basys-3 board
├── SPI_Term_Project.xpr   Vivado project file
└── .gitignore
```

## Hardware and tools

- **Board:** Digilent Basys-3 (Artix-7 `xc7a35tcpg236-1`), using the 100 MHz onboard clock
- **Tools:** Xilinx Vivado (the project file was created with Vivado 2026.1)
- **Language:** Verilog

## Building and programming

1. Clone or download this repo.
2. Open `SPI_Term_Project.xpr` in Vivado. `SPI_top` is already set as the top module.
3. Run **Synthesis → Implementation → Generate Bitstream**.
4. Connect the Basys-3 over USB, open **Hardware Manager**, and program the device.

## Using it on the board

Pin mapping, as defined in `Basys-3-Master.xdc`:

| Signal | Basys-3 part | What it does |
|---|---|---|
| `clk` | Onboard oscillator (W5) | 100 MHz system clock |
| `reset` | BTNC (U18) | Resets the Master and both Slaves |
| `start` | BTNU (T18) | Starts one transfer (rising edge) |
| `slave_select` | SW5 (V15) | `0` = Slave 1, `1` = Slave 2 |
| `in[3:0]` | SW0–SW3 | Word the Master sends |
| `in[7:4]` | SW8–SW11 | Slave 1's response word |
| `in[11:8]` | SW12–SW15 | Slave 2's response word |
| `out[3:0]` | LD0–LD3 | What the Master received |
| `out[7:4]` | LD8–LD11 | What Slave 1 received |
| `out[11:8]` | LD12–LD15 | What Slave 2 received |
| `busy` | LD6 | On while a transfer is running |

**To run a transfer:**

1. Press BTNC once to reset.
2. Set the Master's word on SW0–SW3, and the Slaves' response words on SW8–SW11 and SW12–SW15.
3. Choose a Slave with SW5.
4. Press BTNU. `busy` (LD6) lights up.
5. Wait about 4 seconds for it to go off. The LEDs now show the result.

**Example** (Master word `1001`, Slave 1 response `0110`, SW5 = 0):

- LD0–LD3 show `0110`, the Master received Slave 1's response.
- LD8–LD11 show `1001`, Slave 1 received the Master's word.
- LD12–LD15 stay at their old value, because Slave 2 was never selected.

We tested with these combinations and got correct results in both directions, with both Slaves:

| Master sends | Slave 1 responds | Slave 2 responds |
|---|---|---|
| `1001` | `0110` | `1000` |
| `1101` | `1011` | `0101` |
| `0001` | `1110` | `1000` |

## How it works

### Master (`master.v`)

The Master is a two-state machine: `IDLE` and `TRANSFER`.

- **IDLE:** `sclk` and `busy` are low, and both chip-selects are high (deselected). When a start pulse arrives, the Master loads the TX shift register from `data_in`, puts the most significant bit on MOSI, pulls the chosen chip-select low, raises `busy`, and moves to `TRANSFER`.
- **TRANSFER:** A 26-bit counter counts up to `HALF_PERIOD - 1`, and each time it wraps, `sclk` toggles.
  - **Rising edge:** the Master samples MISO into its RX shift register.
  - **Falling edge:** it shifts the TX register and puts the next bit on MOSI.
  - After the fourth bit, it copies the RX register to `data_out`, releases both chip-selects, clears `busy`, and goes back to `IDLE`.

### Slave (`slave.v`)

Both Slaves are the same module, instantiated twice. A Slave doesn't use `sclk` as a clock; it runs on the system clock and detects `sclk` edges by remembering the previous value.

- While its chip-select is high, it clears its counters and keeps MISO released.
- When chip-select drops, it loads its response word and presents the top bit on MISO right away.
- On each **rising** `sclk` edge it shifts in a bit from MOSI. After four bits the full word is copied to `received_data`.
- On each **falling** edge it shifts out the next response bit.

### Top module (`SPI_top.v`)

Instantiates the Master and both Slaves and splits the 12-bit `in`/`out` buses into three 4-bit fields. It also turns the raw button signal into a **single-clock-cycle pulse** by detecting the rising edge, so holding the button down doesn't retrigger transfers.

### SPI mode

The behaviour matches SPI **mode 0**: `sclk` idles low, data is sampled on the rising edge and updated on the falling edge, most significant bit first.

## Clock speed

`sclk` is generated inside the Master from the 100 MHz system clock:

```
f_sclk = f_clk / (2 × HALF_PERIOD)
```

`HALF_PERIOD` is set to `50,000,000` in `SPI_top.v`, which gives roughly a **1 Hz** SCLK. That's deliberately slow so the busy LED and result are easy to follow by eye, and a full 4-bit transfer takes about 4 seconds.

To go faster, change the `HALF_PERIOD` value passed to the Master in `SPI_top.v`. The same change is handy for simulation, since waiting for 50 million clock cycles per half-period isn't practical in a testbench.

## Limitations

- Fixed 4-bit transfers. Going to 8 bits would mean widening the shift registers and bit counters.
- The default SCLK is 1 Hz, which is a demo speed rather than a realistic one.
- The Slaves are simple response registers, not models of any specific real device.
- The repo doesn't include a simulation testbench.

## Acknowledgements

Thanks to Dr. Srinivas Boppu for guiding the course and project.
