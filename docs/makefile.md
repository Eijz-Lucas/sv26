# **数字IC设计仿真环境使用教程**

# 目录

# 修订记录

| 日期       | 修订版本 | 描述                                 | 作者   |
| ---------- | -------- | ------------------------------------ | ------ |
| 2017-02-05 | 1.0      | 初稿完成                             | 伍元聪 |
| 2018-09-23 | 1.1      | 增加pyauto功能脚本                   | 伍元聪 |
| 2020-04-16 | 1.2      | 增加数字后端综合与形式验证功能脚本   | 伍元聪 |
| 2021-07-01 | 1.3      | 增加create_eda_env命令，修改命令描述 | 伍元聪 |
| 2026-5-13  | 2.0      | 增加了对Verilator, CoCoTB, SpinalHDL等支持， 删除原来环境中失效的功能 | 刘子杰 | 
[toc]

# 环境依赖

## Verilator
`Verilator 5.042 2025-11-02 rev v5.042-51-gd91574507`
官方文档https://verilator.org/guide/latest/
```sh
echo "export PATH=/home/liuzijie/verilator-install/usr/local/bin:$PATH" >> ~/.zshrc
echo "export VERILATOR_ROOT=/home/liuzijie/verilator-install/usr/local/share/verilator" >> ~/.zshrc 
```
安装检查
```sh
verilator --version
#Verilator 5.042 2025-11-02 rev v5.042-51-gd91574507
```

## CoCoTB
`cocotb = 2.0.0`
官方文档https://docs.cocotb.org/en/stable/quickstart.html
安装检查
```sh
cocotb-config --version
#2.0.0
```

## SpinalHDL
官方文档https://spinalhdl.github.io/SpinalDoc-RTD/zh_CN/master/SpinalHDL/Getting%20Started/Install%20and%20setup.html

# 建立环境

在`.bashrc`文件或`.zshrc`文件添加如下代码，使用命令`create_eda_prj <project_name> [parent_dir]`克隆项目模板
```sh
create_eda_prj() {
  local prj_name="$1"
  local parent_dir="${2:-$PWD}"

  if [ -z "$prj_name" ]; then
    echo "Usage: create_eda_prj <project_name> [parent_dir]" >&2
    return 2
  fi

  case "$parent_dir" in
    "~") parent_dir="$HOME" ;;
    "~/"*) parent_dir="$HOME/${parent_dir#~/}" ;;
  esac

  local template_repo="$HOME/prj/eda_env/eda_env"
  local prj_dir="$parent_dir/$prj_name"

  if [ ! -d "$template_repo" ]; then
    echo "Template path not found: $template_repo" >&2
    return 1
  fi

  if [ -e "$prj_dir" ]; then
    echo "Target already exists: $prj_dir" >&2
    return 1
  fi

  mkdir -p "$parent_dir" || return 1

  git clone --branch release --single-branch --depth 1 "$template_repo" "$prj_dir" || return $?

  rm -rf "$prj_dir/.git" || return 1

  echo "Created EDA project: $prj_dir (from $template_repo:release, .git removed)"
}
```

该命令将会自动创建设计环境所需的文件夹和部分所需的文件，包括：
-  docs 项目文档(包括环境使用说明)
-  backend 数字后端工作路径
-  rtl RTL设计文件路径
-  simfile 前后仿文件列表路径
-  testbench tb文件路径
-  nLint nLint规则文件路径
-  tsk 仿真时间尺度文件路径
-  fsdb 仿真波形文件路径
-  log 日志文件路径

# EDA工具Docker环境

`dsh; eda`

该命令将进入所有数字IC EDA软件环境，**本文档中所有需要DC/VCS/Verdi的命令需在EDA Docker环境中执行(或使用dmk代替make:dmk会进入EDA Docker环境运行make)**

# 数字前端

## 文件准备

若要完成整个数字前端仿真流程工作，需在建立完目录后做以下工作

- 将源文件（.v文件）放置到`./rtl/`目录下，tb文件（.v/.sv/）放置到`./testbench/`目录下，如果使用CoCoTB，将文件放在`./testbench/cocotb/`目录下
- 建议使用自动化生成testbench文件命令：`pyauto tbgen ./rtl/xx.v ./testbench/`
- 可以使用`./testbench/cocotb/base.py`构建软硬件协同的验证框架，具体见
<!-- TODO 加入base.py -->
- 根据当前的仿真任务，将仿真所需的文件列表放入`./simfile/`目录下并用顶层名命名
- 若要修改仿真时间尺度，在`./tsk/`目录下的`timescale.v`文件中修改仿真时间尺度规定，默认如    
```
`timescale 1ns/1ps
```
<!-- TODO 修改timscale.v的位置，为啥放./tsk/下面，莫名其妙 -->

## VCS仿真

`dmk vcs-<SIM_TOP>`

该命令将启用VCS仿真，`<SIM_TOP>`需填入仿真顶层，参加仿真的文件为`simfile/<SIM_TOP>.f`文件列表中的文件，产生的报告将保存在`./log/sim/vcs_<SIM_TOP>.log`

> vcs仿真时SIM_TOP和dut顶层module名可以不一致，VCS会自动找仿真顶层

## Verilator + CoCoTB仿真

`make ctb-<SIM_TOP>`

该命令将启用VCS仿真，`<SIM_TOP>`需填入仿真顶层，参加仿真的文件为`simfile/<SIM_TOP>.f`文件列表中的文件，CoCoTB将调用`./testbench/cocotb/<SIM_TOP>/test_<SIM_TOP>.py`作为Python测试文件，产生的报告将保存在`./log/sim/cocotb_<SIM_TOP>.log`

> 修改EXTRA_ARGS参数后需要重新编译才会生效，重新编译需要手动删除./builds/下的对应文件夹

## Verdi查看波形

`dmk verdi-<SIM_TOP>`

该命令启用Verdi查看波形，默认打开`./fsdb/<SIM_TOP>.fsdb`波形文件

## nLint代码风格检查

`dmk nlint`

该命令将调用nLint对`./lintfile/<LINT_TOP>.list`文件列表中的文件进行代码风格检查，产生的报告保存在`./log/nlintg/nLint.log`中

## vlint代码风格检车

该命令将调用Verilator对`./lintfile/<LINT_TOP>.list`文件列表中的文件进行代码风格检查

## SpinalHDL工具链

项目目录下的build.sbt中定义了SpinalHDL的版本、库和sbt项目名
项目目录下的.scalafmt.conf定义了scala代码格式化参数

`make sbt-compile` 编译当前所有的包
`make sbt-clean` 清理编译
`make sbt-<SBT_PKG> [TOP=SBT_TOP]`用于生成rtl代码，默认使用的生成函数是<SBT_PKG>Generation

> vscode的Metals插件足够好用，还提供了语法高亮，自动补全，语法检查等功能，配置见官方文档
> https://spinalhdl.github.io/SpinalDoc-RTD/zh_CN/master/SpinalHDL/Getting%20Started/Install%20and%20setup.html

## 仿真环境清理

`make clean_sim`

该命令将执行以下操作：

-   清空log目录下的`./log/sim/*.log`文件
-   清空log目录下的`./log/sim/*.xml`文件
-   清空fsdb目录下的`*.fsdb`文件
-   清空`./simv*`
-   清空`./*.csrc`
-   清空`./*.rc`
-   清空`./*.conf`
-   清空`./*.key`



# UVM数字验证

待做
<!-- TODO -->



# 数字后端

## DC逻辑综合

`dmk dc-<DC_TOP>`

该命令首先调用脚本`utils/convert_to_absolute_path.sh`将`./backend/syn/dct/inputs/<DC_TOP>.f`的路径转为绝对路径，将`./backend/syn/dct/inputs/$(DC_TOP).func.sdc`作为约束，产生的报告保存`./backend/syn/dct/dc.log`文件中

>现在的综合脚本使用的是SMIC40工艺库(IC_Debugger项目所用)，计划添加更多工艺库

## DC综合结果备份

`make backup NAME_BP=backupname`

该命令将`./backend/syn/dct/`综合文件以及综合结果备份至`./backend/syn/backup/$(NAME_BP)/`目录下

## DC综合环境清理

`make clean_dc`

该命令将删除dc产生的临时文件、综合输出结果、报告日志等文件

## 其他

待做
<!-- TODO -->

# 自动化脚本命令使用说明

## Python Env
`pyauto cmd $1 $2 $3 $4`

1. generate file list under the specified path
    `pyauto flstgen src dst`
    * src: rtl folder
    * dst: destination file

2. copy file from filelist/folder to destination folder
    `pyauto cpfile src dst`
    * src: filelist or folder
    * dst: destination folder

3. generate simfile filelist according to rtl and testbench
    `pyauto simfilegen src1 src2 dst`
    * src1: rtl folder
    * src2: testbench file
    * dst:  destination file

4. generate testbench
    `pyauto tbgen src dst`
    * src: rtl file
    * dst: destination folder

5. generate testbench for auto generating single port ram model
    `pyauto spramtbgen src dst`
    * src: rtl file
    * dst: destination file

6. generate testbench for auto generating double port ram model
    `pyauto dpramtbgen src dst`
    * src: rtl file
    * dst: destination file

7. generate ram model
    `pyauto ramgen param dst`
    * param: dwidth,awidth,dout_delay,port
    * dst:   destination file or folder

8. generate module top file 
    `pyauto link src dst`
    * src: rtl file list
    * dst: destination file

## Makefile Env
`make cmd SRC1 SRC2 DST`

1. generate file list under the specified path
    `make flstgen SRC1= DST=`
    * SRC1: rtl folder
    * DST: destination file

2. copy file from filelist/folder to destination folder
    `make cpfile SRC1= DST=`
    * SRC1: filelist or folder
    * DST: destination folder

3. generate simfile filelist according to rtl and testbench
    `make simfilegen SRC1= SRC2= DST=`
    * SRC1: rtl folder
    * SRC2: testbench file
    * DST:  destination file

4. generate testbench
    `make tbgen SRC1= DST=`
    * SRC1: rtl file
    * DST: destination folder

5. generate testbench for auto generating single port ram model
    `make spramtbgen SRC1= DST=`
    * SRC1: rtl file
    * DST: destination file

6. generate testbench for auto generating double port ram model
    `make dpramtbgen SRC1= DST=`
    * SRC1: rtl file
    * DST: destination file

7. generate ram model
    `make ramgen SRC1= DST=`
    * SRC1: dwidth,awidth,dout_delay,port
    * DST:   destination file or folder

8. generate module top file 
    `make link SRC1= DST=`
    * SRC1: rtl file list
    * DST: destination file

# 清空工程

`make clearprj`

该命令将完全清空下除了原始makefile模板文件以外的所有文件和目录，**非必要情况下不要使用此命令**

# TODO

- 加入UVM验证环境
- 加入更多后端支持
- 加入基于CoCoTB的验证框架
