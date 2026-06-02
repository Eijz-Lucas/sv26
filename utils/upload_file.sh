#!/bin/bash

# ==========================================
# 请在这里配置你的 FTP/SFTP 服务器信息
# ==========================================
HOST="10.20.26.66:21"  # 服务器地址
USER="student19"                 # 用户名
PASS="3a1ffbaa"                 # 密码
REMOTE_DIR="./demo"     # 远程目标目录              
# ==========================================

# 1. 检查参数
if [ "$#" -ne 1 ]; then
    echo "用法: $0 <filelist.f>"
    echo "示例: $0 my_list.f"
    exit 1
fi

FILELIST="$1"

if [ ! -f "$FILELIST" ]; then
    echo "❌ 错误: 找不到文件列表 '$FILELIST'!"
    exit 1
fi

# 2. 动态获取当前工程文件夹名称并设定远程目录
PROJECT_NAME=$(basename "$PWD")
# 清理路径中多余的斜杠，安全拼接出完整的远程路径
REMOTE_DIR="${REMOTE_BASE_DIR%/}/${PROJECT_NAME}"

echo "📂 当前工程文件夹: $PROJECT_NAME"
echo "🌐 远程目标目录: $REMOTE_DIR"
echo "正在解析路径列表: $FILELIST ..."

# 3. 构建 lftp 命令
LFTP_CMDS=""

# 使用 mkdir -p 创建远程文件夹（如果已存在则无视，如果不存在则自动创建）
LFTP_CMDS+="mkdir -p \"${REMOTE_DIR}\""$'\n'
# 切换进该文件夹
LFTP_CMDS+="cd \"${REMOTE_DIR}\""$'\n'

FILE_COUNT=0
DIR_COUNT=0
MISSING_COUNT=0

# 逐行读取 .f 文件
while IFS= read -r filepath || [ -n "$filepath" ]; do
    # 去除可能存在的 Windows 换行符 (\r)
    filepath=$(echo "$filepath" | tr -d '\r')
    
    # 跳过空行
    if [ -z "$filepath" ]; then
        continue
    fi

    # 判断是普通文件、文件夹还是不存在
    if [ -f "$filepath" ]; then
        # 传输文件，默认覆盖同名文件
        LFTP_CMDS+="put \"${filepath}\""$'\n'
        ((FILE_COUNT++))
    elif [ -d "$filepath" ]; then
        # 传输文件夹，递归上传，默认覆盖更新同名文件
        LFTP_CMDS+="mirror -R \"${filepath}\""$'\n'
        ((DIR_COUNT++))
    else
        echo "⚠️ 警告: 路径 '$filepath' 不存在，已自动跳过。"
        ((MISSING_COUNT++))
    fi
done < "$FILELIST"

LFTP_CMDS+="bye"$'\n'
TOTAL_VALID=$((FILE_COUNT + DIR_COUNT))

# 4. 评估并执行传输
if [ "$TOTAL_VALID" -eq 0 ]; then
    echo "❌ 错误: 列表中没有找到任何有效的文件或文件夹可以传输。"
    exit 1
fi

echo "✅ 解析完毕！准备传输 $FILE_COUNT 个文件 和 $DIR_COUNT 个文件夹 到 $HOST 的 $REMOTE_DIR ..."

# 执行 lftp 批量传输
# 如果使用 SFTP，请将下方的 lftp 改为 lftp -u "${USER}","${PASS}" sftp://"${HOST}"
lftp -u "${USER}","${PASS}" "${HOST}" <<EOF
$LFTP_CMDS
EOF

# 5. 检查最终结果
if [ $? -eq 0 ]; then
    echo "🎉 成功: 批量传输完成！(成功识别: $FILE_COUNT 文件, $DIR_COUNT 文件夹 | 跳过无效路径: $MISSING_COUNT 个)"
else
    echo "❌ 失败: 传输过程中出现网络或权限错误，请检查服务器配置或账号权限。"
fi