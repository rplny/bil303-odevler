`timescale 1ns/1ps

// Görev A: 8-Bit Register Modülü
module register_8bit (
    input  logic       clk,
    input  logic       rst,
    input  logic       en,
    input  logic [7:0] d,
    output logic [7:0] q
);

    always_ff @(posedge clk or posedge rst) begin
        if (rst)
            q <= 8'd0; // Asenkron sıfırlama
        else if (en)
            q <= d;    // Yükselen saat kenarında veri yazma
    end

endmodule

// Görev B: Program Sayacı (Program Counter) Modülü
module program_counter (
    input  logic       clk,
    input  logic       rst,
    input  logic       en,
    input  logic       jump_en,
    input  logic [7:0] jump_addr,
    output logic [7:0] pc
);

    logic [7:0] pc_next;

    // 2:1 MUX + Toplayıcı (+1) kombinasyonel mantığı
    assign pc_next = jump_en ? jump_addr : (pc + 8'd1);

    // register_8bit modülünün örneklenmesi (instantiation)
    register_8bit pc_reg (
        .clk (clk),
        .rst (rst),
        .en  (en),
        .d   (pc_next),
        .q   (pc)
    );

endmodule
