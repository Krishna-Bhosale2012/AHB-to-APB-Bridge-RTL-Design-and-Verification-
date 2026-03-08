// 
//  MODULE   : ahb_slave_part.v
//  ROLE     : AHB Slave Interface - 1) receive AHB transfers,
//             2) latch control signals 3) HREADY stall
// 
`default_nettype none

module ahb_slave_part (
    //  Clock & Reset 
    input  wire HCLK,
    input  wire HRESETn,        

    //  AHB Slave Ports (recieve AHB master signals) 
    input  wire HSEL,
    input  wire HWRITE,
    input  wire [31:0]HADDR,
    input  wire [1:0]HTRANS,
    input  wire [31:0]HWDATA,
    
    //  AHB feedback  (to AHB master signals) 
    output reg  HREADY,          // important, must be driven low immediately
    output wire HRESP,           // standard 
    output reg  [31:0] HRDATA,


    //  communicate the APB FSM (receive from apb) 
    input  wire apb_done,       
    input  wire [31:0] PRDATA,         

    //  To APB FSM  (tell the apb part)
    output reg  [31:0] latched_addr,
    output reg  [31:0] latched_wdata,
    output reg  latched_write,
    output reg  valid_transfer
);

    
    reg write_pending;          // flag to signify write to apb, we need to read the ahb master data next phase.


    assign HRESP = 1'b0;        // always make low, shows no error 

    always @(posedge HCLK or negedge HRESETn) begin

        if (!HRESETn) begin
            latched_addr    <= 32'b0;
            latched_wdata   <= 32'b0;
            latched_write   <= 1'b0;
            valid_transfer  <= 1'b0;
            write_pending   <= 1'b0;
            HREADY          <= 1'b1;   // bus idle on reset
            HRDATA          <= 32'b0;
        end 
        
        else begin

            
            valid_transfer <= 1'b0;     //  DEFAULT:  valid_transfer = 0 after each cycle ─

            if (HSEL && HREADY && HTRANS[1]) begin      // latch the data onto bridge side
                latched_addr   <= HADDR;
                latched_write  <= HWRITE;
                valid_transfer <= 1'b1;

                HREADY  <= 1'b0;        // stall AHB master while APB transfer is going

                write_pending  <= HWRITE;   // for write phase we need to capture the hdata line next cycle
            end

            if (write_pending) begin
                latched_wdata <= HWDATA;        // latch the data that needs to be sent to apb
                write_pending <= 1'b0;
            end

            // APB done -> release the AHB master
            // pending apb logic aaaaahhhh 
            if (apb_done) begin
                HREADY <= 1'b1;     //signify ready to resume ahb pipeline

                // forward read data back to AHB master incase of read
                if (!latched_write)
                    HRDATA <= PRDATA;
            end

        end
    end

endmodule