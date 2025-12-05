# This file is public domain, it can be freely copied without restrictions.
# SPDX-License-Identifier: CC0-1.0

# test_my_design.py (simple)

import cocotb
from cocotb.triggers import Timer
from cocotb.handle import Immediate
import logging

def create_logger(logger_name: str, file_name: str = '', file_handler: bool = False, console_handler: bool = False): 
    logger = logging.getLogger(logger_name)
    logger.setLevel(logging.DEBUG)
    formatter = logging.Formatter("%(asctime)s - %(name)s - %(levelname)s - %(message)s")
    if file_handler and file_name:
        file_h = logging.FileHandler(file_name, 'w')
        file_h.setLevel(logging.DEBUG)
        file_h.setFormatter(formatter)
        logger.addHandler(file_h)
    if console_handler:
        console_h = logging.StreamHandler();
        console_h.setLevel(logging.DEBUG)
        console_h.setFormatter(formatter)
        console_h.addHandler(console_h)
    return logger

@cocotb.test()
async def my_first_test(dut):
    """Try accessing the design."""

    for _ in range(10):
        dut.clk.value = 0
        await Timer(1, unit="ns")
        dut.clk.value = 1
        await Timer(1, unit="ns")

    logger = create_logger("logger_test", "my_logger.log", True)
    # =================logger test=================
    logger.info("this is a info message")
    logger.debug("this is a debug message")
    logger.warning("this is a warning")
    logger.error("this is a error message")
    logger.critical("this is a critical message")
    logger.fatal("this is a fatal message\n")

    # =================package test=================
    # logger.info("package foo is %d", cocotb.packages.my_package.foo.value)

    # =================set Immediate test=================
    # logger.info("set my_signal_2 to 1 immediately")
    # dut.my_signal_2.set(Immediate(1))
    # logger.info("my_signal_2 is %d", dut.my_signal_2.value)
    
    # =================pass test=================
    cocotb.pass_test("======================")


# test_my_design.py (extended)

import cocotb
from cocotb.triggers import FallingEdge, Timer
from cocotb.binary import BinaryValue

async def generate_clock(dut):
    """Generate clock pulses."""

    for _ in range(10):
        dut.clk.value = 0
        await Timer(1, unit="ns")
        dut.clk.value = 1
        await Timer(1, unit="ns")


@cocotb.test()
async def my_second_test(dut):
    """Try accessing the design."""
    logger_2 = create_logger("logger2","my_logger_2.log",True)
    logger_2.info("second test start")
    cocotb.start_soon(generate_clock(dut))  # run the clock "in the background"

    await Timer(5, unit="ns")  # wait a bit
    await FallingEdge(dut.clk)  # wait for falling edge/"negedge"
    dut.a.value = 1
    await Timer(3, unit="ns")
    cocotb.log.info("signal b is %s", dut.b.value)
    assert int(dut.b.value) == int(dut.a.value) + 1
