# SPI Master with Two Slaves (Basys-3)

This is our term project for EC2L103 (Digital Electronic Circuits) at IIT Bhubaneswar. It's an SPI Master and two SPI Slaves written in Verilog, running on a Basys-3 FPGA board. The Master sends a 4-bit word to whichever Slave you pick and gets a 4-bit word back at the same time. Everything is shown on the board's LEDs, and the clock is slow enough (about 1 Hz) that you can actually watch it happen.

Made by Vaibhav Katta (25EC01049) and Maddela Sai Saketh Reddy (25EC01020), under Dr. Srinivas Boppu. The full report is `DEC_PROJECT_REPORT.docx`.

## Files

- `SPI_top.v` - top module. Connects the Master and both Slaves to the board's switches, buttons and LEDs.
- `master.v` - the SPI Master.
- `slave.v` - the SPI Slave (used twice).
- `Basys-3-Master.xdc` - pin constraints for the Basys-3.
- `SPI_Term_Project.xpr` - the Vivado project.

## How it works

SCLK and MOSI are shared by both Slaves. Each Slave has its own active-low chip select, and a switch decides which one the Master pulls low. MISO is also shared, so a Slave only drives it while it's selected and leaves it high-impedance otherwise. That way the two Slaves don't clash.

The Master is a simple two-state machine (IDLE and TRANSFER). On start, it loads the word to send, puts the first bit on MOSI, and pulls the chosen chip select low. After that, a counter toggles SCLK. On each rising edge it reads a bit from MISO, and on each falling edge it moves on to the next bit to send. After four bits it saves what it received, releases both chip selects and goes back to idle.

The Slaves don't use SCLK as a clock. They run off the 100 MHz system clock and spot SCLK edges by comparing it with its previous value. When chip select goes low, a Slave loads its response word and puts the top bit on MISO. It then reads MOSI on rising edges and shifts out the next response bit on falling edges. Bits go out most significant first, and SCLK idles low (SPI mode 0).

The start button goes through a small edge detector in the top module, so holding it down only starts one transfer.

## Clock speed

The Master makes SCLK from the 100 MHz clock using a counter:

    f_sclk = f_clk / (2 x HALF_PERIOD)

`HALF_PERIOD` is 50,000,000 in `SPI_top.v`, which gives roughly 1 Hz, so one transfer takes about 4 seconds. If you want it faster, change that number. You'll also want to lower it for simulation, because waiting 50 million clock cycles per half period is not practical.

## Building it

1. Open `SPI_Term_Project.xpr` in Vivado (`SPI_top` is already the top module).
2. Run synthesis, implementation and generate the bitstream.
3. Connect the Basys-3 and program it from Hardware Manager.

The board is the Basys-3 with the Artix-7 `xc7a35tcpg236-1`.

## Using it on the board

Inputs:

- BTNC: reset
- BTNU: start a transfer
- SW5: choose the Slave (0 is Slave 1, 1 is Slave 2)
- SW0-SW3: the word the Master sends
- SW8-SW11: Slave 1's response word
- SW12-SW15: Slave 2's response word

Outputs:

- LD0-LD3: what the Master received
- LD8-LD11: what Slave 1 received
- LD12-LD15: what Slave 2 received
- LD6: busy, on while a transfer is running

To try it, press reset, set the switches, pick a Slave with SW5 and press BTNU. LD6 turns on, and after about 4 seconds it turns off and the LEDs show the result.

For example, with the Master word set to 1001, Slave 1's response set to 0110 and SW5 at 0, LD0-LD3 end up showing 0110 and LD8-LD11 show 1001. LD12-LD15 don't change because Slave 2 wasn't selected.

## Testing

We checked it with a few different sets of inputs on both Slaves, and each side received exactly what the other sent.

| Master | Slave 1 | Slave 2 |
|--------|---------|---------|
| 1001   | 0110    | 1000    |
| 1101   | 1011    | 0101    |
| 0001   | 1110    | 1000    |

## Limitations

- Transfers are fixed at 4 bits.
- The Slaves just return whatever you set on the switches. They aren't models of a real device.
- There's no simulation testbench in this repo.
