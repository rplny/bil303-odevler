module testbench;
    logic clk, rst;
    riscv_single_cycle dut (.clk(clk), .rst(rst));
    always #5 clk = ~clk;

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, testbench);
        clk = 0;
        rst = 1;
        #12 rst = 0;
        #120;
        $display("x1=%0d x2=%0d x3=%0d x4=%0d x5=%0d x6=%0d x7=%0d",
            dut.rf.regs[1], dut.rf.regs[2], dut.rf.regs[3],
            dut.rf.regs[4], dut.rf.regs[5], dut.rf.regs[6],
            dut.rf.regs[7]);
        $display("RAM[4]=%0d", dut.dmem.ram[1]);
        $finish;
    end
endmodule
