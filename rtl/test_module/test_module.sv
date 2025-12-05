module test_module (
    input  logic       clk,
    input  logic       rst_n,
    input  logic [7:0] a,
    output logic [7:0] b_r
);

    logic [7:0] b;
    always_ff @(posedge clk or negedge rst_n) begin : pipeline
        if (~rst_n) begin
            b_r <= 'd0;
        end else begin
            b_r <= b;
        end
    end
    adder u_adder (
        .a(a),
        .b(b)
    );

endmodule
