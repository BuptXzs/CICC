// ============================================================================
// RV32 整数寄存器堆自检测试平台
//
// 验证约定：
// - 在有效时钟边沿之外驱动写控制信号，避免激励与采样竞争。
// - 组合读输出稳定后再采样，不在改变地址的同一时刻立即比较。
// - 使用四态比较，防止未知值 X 被意外忽略。
// - 统一统计失败次数，并在结尾输出唯一、明确的测试结论。
// ============================================================================

`timescale 1ns / 1ps

module tb_regfile();

reg         clk;
reg         rst;
reg         we;
reg  [4:0]  waddr;
reg  [31:0] wdata;
reg  [4:0]  raddr1;
reg  [4:0]  raddr2;
wire [31:0] rdata1;
wire [31:0] rdata2;

integer error_count;
integer test_count;

// 被测模块例化。
regfile dut(
    .clk    (clk),
    .rst    (rst),
    .we     (we),
    .waddr  (waddr),
    .wdata  (wdata),
    .raddr1 (raddr1),
    .rdata1 (rdata1),
    .raddr2 (raddr2),
    .rdata2 (rdata2)
);

// 这里使用阻塞赋值是仿真时钟发生器的常见写法，不属于可综合时序逻辑。
initial clk = 1'b0;
always #5 clk = ~clk;

initial begin
    rst         = 1'b1;
    we          = 1'b0;
    waddr       = 5'd0;
    wdata       = 32'd0;
    raddr1      = 5'd0;
    raddr2      = 5'd0;
    error_count = 0;
    test_count  = 0;
end

// ---------------------------------------------------------------------------
// 可复用的激励与检查任务
// ---------------------------------------------------------------------------

// 让写使能恰好覆盖一个上升沿，随后恢复空闲状态。
task write_reg(input [4:0] addr, input [31:0] data);
    begin
        @(negedge clk);
        we    = 1'b1;
        waddr = addr;
        wdata = data;

        @(posedge clk);
        #1;
        we    = 1'b0;
        waddr = 5'd0;
        wdata = 32'd0;
    end
endtask

// 设置读地址后等待组合多路选择器稳定，并在再次改变地址之前完成比较。
// 这一顺序用于消除旧版测试平台中的采样竞争。
task check_read1(input [4:0] addr, input [31:0] expected_data);
    begin
        raddr1 = addr;
        #1;
        test_count = test_count + 1;
        if (rdata1 !== expected_data) begin
            error_count = error_count + 1;
            $display("FAIL %0d: read1 addr=%0d data=%h expected=%h time=%0t",
                     test_count, addr, rdata1, expected_data, $time);
        end
        raddr1 = 5'd0;
    end
endtask

task check_read2(input [4:0] addr, input [31:0] expected_data);
    begin
        raddr2 = addr;
        #1;
        test_count = test_count + 1;
        if (rdata2 !== expected_data) begin
            error_count = error_count + 1;
            $display("FAIL %0d: read2 addr=%0d data=%h expected=%h time=%0t",
                     test_count, addr, rdata2, expected_data, $time);
        end
        raddr2 = 5'd0;
    end
endtask

task check_dual_reg(
    input [4:0]  addr1,
    input [4:0]  addr2,
    input [31:0] expected_data1,
    input [31:0] expected_data2
);
    begin
        raddr1 = addr1;
        raddr2 = addr2;
        #1;
        test_count = test_count + 1;
        if ((rdata1 !== expected_data1) || (rdata2 !== expected_data2)) begin
            error_count = error_count + 1;
            $display("FAIL %0d: dual addr1=%0d data1=%h expected1=%h addr2=%0d data2=%h expected2=%h time=%0t",
                     test_count, addr1, rdata1, expected_data1,
                     addr2, rdata2, expected_data2, $time);
        end
        raddr1 = 5'd0;
        raddr2 = 5'd0;
    end
endtask

// 在不改变当前读地址的情况下检查两个读端口。
// 该任务用于比较同一个写入边沿之前的旧值和之后的新值。
task check_dual_stable(
    input [31:0] expected_data1,
    input [31:0] expected_data2
);
    begin
        test_count = test_count + 1;
        if ((rdata1 !== expected_data1) || (rdata2 !== expected_data2)) begin
            error_count = error_count + 1;
            $display("FAIL %0d: stable data1=%h expected1=%h data2=%h expected2=%h time=%0t",
                     test_count, rdata1, expected_data1,
                     rdata2, expected_data2, $time);
        end
    end
endtask

// ---------------------------------------------------------------------------
// 定向测试序列
// ---------------------------------------------------------------------------

initial begin
    // 先施加两个同步复位边沿，并在任何写入之前检查初始状态。
    // x1 与 x31 的组合同时覆盖普通地址和最高地址。
    repeat (2) @(posedge clk);
    #1;
    check_dual_reg(5'd1, 5'd31, 32'd0, 32'd0);

    @(negedge clk);
    rst = 1'b0;

    // 依次检查基本写读、最高地址、双端口独立读取，
    // 以及两个读端口选择同一个寄存器的情况。
    write_reg(5'd1, 32'h12345678);
    check_read1(5'd1, 32'h12345678);

    write_reg(5'd31, 32'h89ABCDEF);
    check_read2(5'd31, 32'h89ABCDEF);

    write_reg(5'd6, 32'hFF0000FF);
    write_reg(5'd7, 32'h00FFFF00);
    check_dual_reg(5'd6, 5'd7, 32'hFF0000FF, 32'h00FFFF00);
    check_dual_reg(5'd31, 5'd31, 32'h89ABCDEF, 32'h89ABCDEF);

    // 在尝试写入非零值前后分别检查 x0，确认读取恒为 0 且写入被忽略。
    check_dual_reg(5'd0, 5'd0, 32'd0, 32'd0);
    write_reg(5'd0, 32'hDEADBEEF);
    check_dual_reg(5'd0, 5'd0, 32'd0, 32'd0);

    // 写使能无效时，即使写地址和写数据变化，也不能修改目标寄存器。
    @(negedge clk);
    we    = 1'b0;
    waddr = 5'd6;
    wdata = 32'hDEADBEEF;
    @(posedge clk);
    #1;
    waddr = 5'd0;
    wdata = 32'd0;
    check_read1(5'd6, 32'hFF0000FF);

    // 对同一地址连续写入两次，最终必须读到第二次写入的数据。
    write_reg(5'd1, 32'hFFFFFFFF);
    write_reg(5'd1, 32'h11111111);
    check_read1(5'd1, 32'h11111111);

    // 同拍读写：有效边沿之前检查旧值，非阻塞状态更新完成后检查新值。
    @(negedge clk);
    raddr1 = 5'd6;
    raddr2 = 5'd6;
    we     = 1'b1;
    waddr  = 5'd6;
    wdata  = 32'h00000000;
    #1;
    check_dual_stable(32'hFF0000FF, 32'hFF0000FF);

    @(posedge clk);
    #1;
    we    = 1'b0;
    waddr = 5'd0;
    wdata = 32'd0;
    check_dual_stable(32'h00000000, 32'h00000000);
    raddr1 = 5'd0;
    raddr2 = 5'd0;

    // 复位与写使能同时有效时，复位必须优先。
    // 复位后直接读取目标寄存器，不能用 x0 的常量输出代替复位检查。
    @(negedge clk);
    rst    = 1'b1;
    we     = 1'b1;
    waddr  = 5'd6;
    wdata  = 32'hFFFFFFFF;
    @(posedge clk);
    #1;
    rst    = 1'b0;
    we     = 1'b0;
    waddr  = 5'd0;
    wdata  = 32'd0;
    check_dual_reg(5'd6, 5'd1, 32'd0, 32'd0);
    check_read2(5'd31, 32'd0);

    // 最终结果标记可供日志检查和后续自动回归脚本使用。
    if (error_count == 0)
        $display("ALL TESTS PASSED: %0d checks", test_count);
    else
        $display("TEST FAILED: %0d of %0d checks failed",
                 error_count, test_count);

    $finish;
end

endmodule
