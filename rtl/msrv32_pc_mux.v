// =============================================================================
// Module : msrv32_pc_mux
// Description : Program counter MUX. Selects next PC based on core state,
//               branch, trap, interrupt, or reset. Generates instruction
//               address and misaligned instruction detection.
// =============================================================================
module msrv32_pc_mux (
    input  wire        rst_in,
    input  wire [1:0]  pc_src_in,          // PC source select (from machine control)
    input  wire        ahb_ready_in,        // AHB instruction memory ready
    input  wire [31:0] epc_in,             // Exception PC (from csr_file)
    input  wire [31:0] trap_address_in,    // Trap handler address (from csr_file)
    input  wire        branch_taken_in,    // Branch/jump taken (from branch_unit)
    input  wire [31:0] iaddr_in,           // Immediate adder result (for branch)
    input  wire [31:0] pc_in,              // Current PC (from reg_block_1)
    output wire [31:0] iaddr_out,          // Instruction address to memory
    output wire [31:0] pc_plus_4_out,      // PC+4 (to reg_block_2)
    output wire        misaligned_instr_logic_out, // Misalign flag (to machine ctrl)
    output wire [31:0] pc_mux_out          // Next PC (to reg_block_1)
);
    // BOOT address parameter
    parameter BOOT_ADDRESS = 32'h00000000;

    // PC src encoding (from machine control state machine)
    localparam PC_BOOT = 2'b00;  // RESET state
    localparam PC_EPC  = 2'b01;  // TRAP RETURN (mret)
    localparam PC_TRAP = 2'b10;  // TRAP TAKEN
    localparam PC_NEXT = 2'b11;  // Normal operation

    // PC+4
    assign pc_plus_4_out = pc_in + 32'h00000004;

    // Branch target: {iaddr_in[31:1], 1'b0} (LSB forced to 0)
    wire [31:0] branch_target = {iaddr_in[31:1], 1'b0};

    // next_pc: if branch taken use branch target, else PC+4
    wire [31:0] next_pc = branch_taken_in ? branch_target : pc_plus_4_out;

    // pc_mux_out: select source based on machine control state
    assign pc_mux_out = (pc_src_in == PC_BOOT) ? BOOT_ADDRESS  :
                        (pc_src_in == PC_EPC)  ? epc_in        :
                        (pc_src_in == PC_TRAP) ? trap_address_in :
                                                  next_pc;

    // iaddr_out: instruction fetch address
    // If reset: BOOT_ADDRESS, else if ahb_ready: pc_mux_out, else keep iaddr_in
    assign iaddr_out = rst_in       ? BOOT_ADDRESS :
                       ahb_ready_in ? pc_mux_out   :
                                      iaddr_in;     // hold address if not ready

    // misaligned: branch taken and target is not 4-byte aligned (bit[1]=1)
    assign misaligned_instr_logic_out = branch_taken_in & next_pc[1];

endmodule
