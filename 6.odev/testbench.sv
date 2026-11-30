`timescale 1ns/1ps

module tb_program_counter;

    logic       clk;
    logic       rst;
    logic       en;
    logic       jump_en;
    logic [7:0] jump_addr;
    logic [7:0] pc;

    // Tasarım modülünün bağlanması
    program_counter dut (
        .clk       (clk),
        .rst       (rst),
        .en        (en),
        .jump_en   (jump_en),
        .jump_addr (jump_addr),
        .pc        (pc)
    );

    // 10 ns periyotlu saat sinyali (5, 15, 25, 35... ns'lerde yükselen kenar)
    initial clk = 0;
    always #5 clk = ~clk;

    // EPWave dalga formu kaydı
    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_program_counter);
    end

    // Test senaryosu
    initial begin
        // 0 - 12 ns: Asenkron Reset
        rst = 1; en = 0; jump_en = 0; jump_addr = 8'd0;
        #12;

        // 15 ns (1. Saat Vuruşu): Ardışıl artış (PC = 1)
        rst = 0; en = 1; jump_en = 0; jump_addr = 8'd0;
        #10; // t = 22 ns

        // 25 ns (2. Saat Vuruşu): Ardışıl artış (PC = 2)
        #10; // t = 32 ns

        // 35 ns (3. Saat Vuruşu): Ardışıl artış (PC = 3)
        #10; // t = 42 ns

        // 45 ns (4. Saat Vuruşu): Duraklatma (en=0, PC = 3)
        en = 0;
        #10; // t = 52 ns

        // 55 ns (5. Saat Vuruşu): Duraklatma (en=0, PC = 3)
        #10; // t = 62 ns

        // 65 ns (6. Saat Vuruşu): Atlama (Jump -> 20)
        en = 1; jump_en = 1; jump_addr = 8'd20;
        #10; // t = 72 ns

        // 75 ns (7. Saat Vuruşu): Yeni adresten artış (PC = 21)
        jump_en = 0;
        #10; // t = 82 ns

        // 85 ns (8. Saat Vuruşu): Yeni adresten artış (PC = 22)
        #10; // t = 92 ns

        $finish;
    end

    // Konsol çıktısı izleme (Zaman birimi doğrudan ns formatında)
    initial begin
        $timeformat(-9, 0, " ns", 6);
        $display("Zaman    | rst | en | jump_en | jump_addr | pc");
        $display("-----------------------------------------------");
        #10 $display("%t |  %b  | %b  |    %b    |    %2d     | %2d", $time, rst, en, jump_en, jump_addr, pc);
        forever begin
            @(posedge clk);
            #1 $display("%t |  %b  | %b  |    %b    |    %2d     | %2d", $time, rst, en, jump_en, jump_addr, pc);
        end
    end

endmodule
