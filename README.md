# CPU16 · HX7A75T 微程序控制 CPU

Verilog 实现的 16 位 CPU，支持 14 条指令、微指令单步、机器指令单步和串口读回。主存与控制存储器均使用 Vivado Block Memory Generator。工程按 HX7A75A 手册布线，在标注 HX7A75T 的开发板上测试，目标器件为 xc7a75tfgg484-2，时钟 50 MHz，JTAG IDCODE 为 13632093。

## 换电脑快速开始

在 Windows 的短英文路径下打开终端，执行以下命令。也可以直接[下载 ZIP](https://github.com/zongmoseu/fpga-cpu16/archive/refs/heads/main.zip) 并解压。

```powershell
git clone https://github.com/zongmoseu/fpga-cpu16.git CPU16
cd CPU16
```

- **中文注释**　为兼容简体中文 Windows 上的 Vivado 2019.2，`rtl/*.v` 使用 GBK（CP936）。其他编辑器如有乱码，请选择“以编码重新打开”并选 GBK。README 和离线讲解使用 UTF-8。
- **看代码**　从 [CPU 连线](rtl/cpu16.v)、[控制器](rtl/control_unit.v) 和 [微程序对照表](coe/control.lst) 开始。下载后打开 [离线讲解](docs/CPU16.html) 可逐步观察 LOAD A2。
- **只做仿真**　使用 Vivado 2019.2 打开 [project/cpu16.xpr](project/cpu16.xpr)，选择 Run Behavioral Simulation。无需连接开发板。求和结果应为 M[A4] = 13BA，即十进制 5050。
- **使用实板**　确认板型、引脚和时钟匹配，安装 Vivado 硬件驱动，在设备管理器查看实际串口号。例如 COM5 用 `./02_Program_SRAM.cmd -Port COM5` 下载并复测，再用 `./01_Demo.cmd -Port COM5` 打开菜单。下载会替换当前 FPGA 配置，断电失效。
- **定位 Vivado**　若脚本找不到工具，在当前 PowerShell 设置 `$env:XILINX_VIVADO = 'C:\Xilinx\Vivado\2019.2'`，改成实际安装目录，再从该窗口运行脚本。

## 操作速查

把完整目录放在较短的英文路径，例如 D:\CPU16。不要在压缩包里直接启动。双击 **docs/CPU16.html** 可离线查看八步实测记录、读代码路线和自测题。若只是现场演示，不用重新综合。

| 想做什么 | 操作 |
|---|---|
| 当前板已下载 | 双击 01_Demo.cmd，输入 0 到 7 运行程序。输入 ? 读当前状态，T 逐步读出 LOAD A2，V 复测全部，Q 退出。 |
| 断电后重新演示 | 仅接这块 HX 板，双击 02_Program_SRAM.cmd。脚本将 bit/board_top.bit 写入 FPGA 易失配置区，随后串口复测。不改写 Flash。 |
| 打开 Vivado 工程 | 打开 project/cpu16.xpr。综合顶层 board_top，仿真顶层 tb_demo。若提示生成两个 IP 的输出文件，选择 Generate。 |
| 看原始仿真波形 | 双击 03_Wave.cmd，或在一个未启动仿真的 Vivado Tcl Console 中执行 source D:/CPU16/tools/show_wave.tcl，按实际路径调整。 |
| 测试新的程序 | 把主存 COE 拖到 04_Practice.cmd，等待 CUSTOM_HALT 和 STORE 输出。双击则默认测试 coe/practice.coe。 |
| 用新题生成比特流 | 把同一份 COE 拖到 05_Build_COE.cmd，通过自定义仿真后综合。新文件在窗口最后显示的运行目录下的 results/board_top.bit。 |
| 下载自己的题 | 将新生成的 board_top.bit 拖到 06_Load_BIT.cmd。使用 01_Demo.cmd 的 ? 读结果。用 02 恢复默认演示。 |

串口默认为 COM4，115200 8N1。先关闭占用 COM4 的串口助手。端口变动时可在工程目录运行 `./01_Demo.cmd -Port COM5`。若用另一台电脑，在 tools/lab.ps1 中检查 Vivado 安装位置，或从 Vivado 命令环境启动。不要对 Nexys 4 DDR 或 Zynq 板套用 HX 引脚。

## 板上演示

SW6 切到数码管，SW5 不参与。按板面标号找键，KEY1 和 SW1 都对应代码下标 0。先拨 SW3、SW2、SW1，再按下并松开 KEY1 锁定程序，然后按 KEY2 运行。开关上为 1，下为 0。上电默认自动执行 00 求和程序。

| SW3 SW2 SW1 | 入口 | 演示内容 | 第 0 页停机显示 |
|---|---|---|---|
| 000 | 00 | 1 至 100 求和，M[A4] | 000013bA |
| 001 | 10 | 6 × 5 | 0000001E |
| 010 | 20 | −6 × 5 | FFFFFFE2 |
| 011 | 30 | −6 × (−5) | 0000001E |
| 100 | 40 | −31 ÷ 5，商 −6 余 −1 | FFFAFFFF |
| 101 | 50 | 与、或、非、右移和左移 | 00008002 |
| 110 | 60 | 正、零、负分支及 JMP | 0000600d |
| 111 | 70 | 综合运算，ACC=90 | 0000005A |

- KEY1 同步复位并暂停。复位时 PC 与 MAR 指向入口，RAM 不清空。程序会初始化自己需要的工作单元。
- KEY2 运行或暂停。示例不到一毫秒就结束，看中间值请先复位，在暂停状态按 KEY3。停机后重新开始需先按 KEY1。
- KEY3 单步。SW4 向下走一条微指令，向上执行到本条机器指令结束。每次按键保持约 0.1 秒。
- KEY4 翻页。第 0 页显示本例结果，未停机时显示 PC、IR、ACC。第 1 页固定显示 PC、IR、ACC，第 2 页显示 CAR、MAR、MBR，第 3 页显示 BR、DR，第 4 页显示 ACC、MR，第 5 页显示 CBR，第 6 页显示 01234567 检查顺序。各页为十六进制。
- LED1 是心跳，LED2 停机，LED3 故障，LED4 运行或步进。显示屏与双色 LED 复用。手册文字和 PNP 图的位选极性相反，默认按图采用低有效。如果 SW6 已选数码管却重影，可按住 KEY1 再点按 KEY4 切换位选后松开，重新运行。也可在串口菜单输入 S 切换。该设置不写 Flash。
- 输入 R 回到 00 暂停，M 微步，I 执行到一条指令结束，G 连续运行，P 暂停。在停机状态输入 :A4 或 :D0 可读任意单元，例如 :A3 应为 FFFF。默认页 0 的求和模式显示当前观察地址，按 0 恢复 A4。
- 问号触发串口返回一行 40 个十六进制字符。依次为 C016、状态、PC、IR、MAR、CAR、MBR、BR、ACC、MR、DR、RAM 数据、当前地址。状态字节的位 7 到 4 依次为故障、停机、运行请求、控制字就绪，低 3 位为程序编号。一次读完再发下一条。

## 上机只换主存 COE

1. 复制 coe/practice.coe，保留前两行、逗号和末尾分号。每行数据有 16 个字，00 在第一行数据开头，A0 在第 11 行数据开头。每个字写四位十六进制。程序从 00 开始，以 0700 停机。数据和程序不要重叠。
2. 本例为 02A0、03A1、01A4、0700。A0=0007，A1=FFFD。加法结果 0004。只把 03A1 改成 04A1 就得到 000A。二者均已在 XSim 验证。用 04 检查，05 生成新 bit，06 临时下载。每次都在 runs 下新建目录，避免误用旧初始化文件。
3. 若要让默认第 0 页显示自定义运算结果，HALT 前加 STORE A4 即 01A4。也可直接按 KEY4 看第 1 页 ACC，乘积看 MR 和 ACC，余数看 DR。不要把 control.coe 当作测试文件。
4. 用 Vivado 图形界面也可以。新建工程副本，双击 main_ram，在 Other Options 的初始化选项选择新 COE，重新生成 IP 输出文件。仿真顶层选 tb_custom，综合顶层仍为 board_top。原 tb_demo 有针对原例子的断言，不能拿它判断不同的题目。tb_custom 的超时上限为 500000 拍。
5. 不喜欢手写十六进制时，可复制 coe/demo.asm，运行 `python tools/assemble.py coe/my.asm` 生成同名 .coe 和 .lst。数字按十六进制解释，地址用 @，数据用 .word，分号后为注释。标签建议使用 loop 等非十六进制名字。此工具只负责组装，板上无需 Python。

## 原始证据与仿真截图

- evidence/tb_demo.wdb 是 Vivado XSim 原始数据库，tb_demo.wcfg 是配置信息。03_Wave.cmd 直接加载数据库和 22 个信号，已预设 9 个时间标记。若看到空白先 Zoom Fit，再按下面范围放大。截图时请保留信号名与时间轴。
- **约 0.68–1.03 μs** 看 LOAD A2。依次关注 car、cbr、fire、mar、mbr、br 和 acc。CAR 刚变化时，ROM 输出会有延迟，以 ready 和 fire 判定有效拍。板上对应 evidence/load.csv。
- **约 205–207.60 μs** 看求和最后一次写回和分支。放大 207.46 μs 附近看 halted、addr 和 ram_q。A4 是结果，A3 是计数值。
- **约 208.54–209.46 μs** 看 −6 × 5，观察入口 20，MR=FFFF 和 ACC=FFE2。**约 210.45–212.02 μs** 可看选做 DIV。
- evidence/tb_demo.log、tb_stress.log、tb_board.log 分别是全部指令、压力测试、按键与串口仿真。board.txt、load.csv、limits.txt 是实板记录，jtag.txt 是下载状态。数码管物理亮度与方向仍以肉眼观察为准。
- bit 下是默认演示的已验证 bit 和布线后报告。边界测试对应 bit/limits.bit，可以直接拖到 06 下载，也可以把 coe/limits.coe 拖到 05 重新构建后再下载，运行 `powershell.exe -NoProfile -File tools/check_limits.ps1`。最后用 02 恢复默认演示。

## 设计文件

- rtl/cpu16.v 只负责例化和连线。reg_pc、reg_mar、reg_mbr、reg_ir、reg_br、reg_acc、reg_mr、reg_dr 分别对应独立寄存器。alu16.v 实现组合运算，div_step.v 为选做除法。
- rtl/control_unit.v 中的 case 只选择入口，C0、C1、C2 决定下一微地址。coe/control.lst 是与 ROM 同步的逐行对照表，C0–C10 完全按课件。tools/microcode.py 用控制位编号生成 ROM 文件。修改微程序后要重新生成 .coe 并重建。
- rtl/board_top.v、panel.v、console.v 属于板外设接口。board/hx75.xdc 遵循 HX 手册的引脚表，KEY1、KEY2 用 LVCMOS15，其余板上端口用 LVCMOS33。
- 需要整套复测时，在 PowerShell 运行 `./tools/lab.ps1 simulate`。重建默认 bit 用 `./tools/lab.ps1 rebuild`。若需从零生成工程用 `./tools/lab.ps1 create`。脚本不覆盖已有工程，所有新运行结果位于 runs 下带时间的目录。
- 参考了 [fpga_cpu 的课程核说明](https://github.com/coisini233333333/fpga_cpu/tree/main/rtl/course) 和 [HX7A75C 约束](https://github.com/coisini233333333/fpga_cpu/blob/main/boards/hx7a75c.xdc)。CPU 核、微程序、测试和板级接口按本次课件与录音另行实现。课上建议的乘积顺序为 MR 高字、ACC 低字。按课件第 15 页对 ACC 做逻辑移位，NOT 则取反 M[X]。
