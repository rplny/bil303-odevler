module program_counter (
    input logic clk, rst, pc_src,
    input logic [31:0] imm_ext,
    output logic [31:0] pc
);
    always_ff @(posedge clk or posedge rst) begin
        if (rst)
            pc <= 32'd0;
        else if (pc_src)
            pc <= pc + imm_ext;
        else
            pc <= pc + 32'd4;
    end
endmodule

module instruction_memory (
    input logic [31:0] addr,
    output logic [31:0] instruction
);
    logic [31:0] rom [0:255];
    integer i;

    initial begin
        for (i = 0; i < 256; i = i + 1) rom[i] = 32'd0;
        $readmemh("program.mem", rom);
    end

    assign instruction = rom[addr[9:2]];
endmodule

module register_file (
    input logic clk, rst, reg_write,
    input logic [4:0] a1, a2, a3,
    input logic [31:0] wd3,
    output logic [31:0] rd1, rd2
);
    logic [31:0] regs [0:31];
    integer i;

    assign rd1 = (a1 == 5'd0) ? 32'd0 : regs[a1];
    assign rd2 = (a2 == 5'd0) ? 32'd0 : regs[a2];

    always_ff @(posedge clk or posedge rst) begin
        if (rst)
            for (i = 0; i < 32; i = i + 1) regs[i] <= 32'd0;
        else if (reg_write && a3 != 5'd0)
            regs[a3] <= wd3;
    end
endmodule

module imm_gen (
    input logic [31:0] instr,
    output logic [31:0] imm_ext
);
    logic [31:0] i_imm, s_imm, b_imm;

    assign i_imm = {{20{instr[31]}}, instr[31:20]};
    assign s_imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};
    assign b_imm = {{19{instr[31]}}, instr[31], instr[7],
                    instr[30:25], instr[11:8], 1'b0};

    assign imm_ext = (instr[6:0] == 7'b0100011) ? s_imm :
                     (instr[6:0] == 7'b1100011) ? b_imm : i_imm;
endmodule

module control_unit (
    input logic [6:0] opcode,
    input logic [2:0] funct3,
    input logic funct7_5,
    output logic reg_write, alu_src, mem_read,
    output logic mem_write, result_src, branch,
    output logic [2:0] alu_control
);
    always_comb begin
        reg_write   = 1'b0;
        alu_src     = 1'b0;
        mem_read    = 1'b0;
        mem_write   = 1'b0;
        result_src  = 1'b0;
        branch      = 1'b0;
        alu_control = 3'b000;

        case (opcode)
            7'b0110011: begin
                reg_write = 1'b1;
                case (funct3)
                    3'b000:  alu_control = funct7_5 ? 3'b001 : 3'b000;
                    3'b111:  alu_control = 3'b010;
                    3'b110:  alu_control = 3'b011;
                    default: alu_control = 3'b000;
                endcase
            end
            7'b0010011: begin
                reg_write = 1'b1;
                alu_src   = 1'b1;
            end
            7'b0000011: begin
                reg_write  = 1'b1;
                alu_src    = 1'b1;
                mem_read   = 1'b1;
                result_src = 1'b1;
            end
            7'b0100011: begin
                alu_src   = 1'b1;
                mem_write = 1'b1;
            end
            7'b1100011: begin
                branch      = 1'b1;
                alu_control = 3'b001;
            end
            default: begin
            end
        endcase
    end
endmodule

module alu_32bit (
    input logic [31:0] a, b,
    input logic [2:0] alu_control,
    output logic [31:0] result,
    output logic zero
);
    always_comb begin
        case (alu_control)
            3'b000:  result = a + b;
            3'b001:  result = a - b;
            3'b010:  result = a & b;
            3'b011:  result = a | b;
            default: result = 32'd0;
        endcase
    end

    assign zero = (result == 32'd0);
endmodule

module data_memory (
    input logic clk, mem_read, mem_write,
    input logic [31:0] addr, wd,
    output logic [31:0] rd
);
    logic [31:0] ram [0:255];
    integer i;

    initial begin
        for (i = 0; i < 256; i = i + 1) ram[i] = 32'd0;
    end

    always_ff @(posedge clk)
        if (mem_write) ram[addr[9:2]] <= wd;

    assign rd = mem_read ? ram[addr[9:2]] : 32'd0;
endmodule

module riscv_single_cycle (
    input logic clk, rst
);
    logic [31:0] pc, instr, imm_ext, rd1, rd2;
    logic [31:0] alu_b, alu_result, mem_rd, result;
    logic [2:0] alu_control;
    logic reg_write, alu_src, mem_read, mem_write;
    logic result_src, branch, zero, pc_src;

    assign pc_src = branch & zero;
    assign alu_b  = alu_src ? imm_ext : rd2;
    assign result = result_src ? mem_rd : alu_result;

    program_counter pc_unit (
        .clk(clk), .rst(rst), .pc_src(pc_src),
        .imm_ext(imm_ext), .pc(pc));

    instruction_memory imem (
        .addr(pc), .instruction(instr));

    control_unit ctrl (
        .opcode(instr[6:0]), .funct3(instr[14:12]),
        .funct7_5(instr[30]), .reg_write(reg_write),
        .alu_src(alu_src), .mem_read(mem_read),
        .mem_write(mem_write), .result_src(result_src),
        .branch(branch), .alu_control(alu_control));

    register_file rf (
        .clk(clk), .rst(rst), .reg_write(reg_write),
        .a1(instr[19:15]), .a2(instr[24:20]),
        .a3(instr[11:7]), .wd3(result),
        .rd1(rd1), .rd2(rd2));

    imm_gen immg (
        .instr(instr), .imm_ext(imm_ext));

    alu_32bit alu (
        .a(rd1), .b(alu_b), .alu_control(alu_control),
        .result(alu_result), .zero(zero));

    data_memory dmem (
        .clk(clk), .mem_read(mem_read), .mem_write(mem_write),
        .addr(alu_result), .wd(rd2), .rd(mem_rd));
endmodule
