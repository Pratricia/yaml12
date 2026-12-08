# yaml12 Roadmap

## 已完成

- 块式 mapping / sequence
- 流式 `[...]` / `{...}`
- 单双引号与转义
- 块标量 `|` / `>`，含 chomping
- anchors / aliases
- tags
- 多文档
- merge key
- YAML / JSON 输出
- CLI
- 34 个单元测试
- 官方 yaml-test-suite 跑分脚本

## 下一阶段

1. **严格错误检测**
   - 拒绝 tab 缩进
   - 拒绝未闭合的流式集合和引号
   - 拒绝非法缩进和重复锚点
   - 目标：无效用例拒绝率从 0% 提升到 50% 以上

2. **块标量边界**
   - 显式缩进指示符（`|2`）
   - `+` 保留全部结尾换行
   - 折叠标量的段落规则

3. **复杂键**
   - `? key` 语法
   - 非标量键

4. **YAML 1.1 类型系统**
   - 布尔、整数、浮点、时间戳的隐式类型
   - 目前统一按字符串处理

5. **提高官方测试集通过率**
   - 有效用例目标 98%
   - 总体目标 85%

6. **发布到 mooncakes.io**
   - `moon publish`
   - 提供 `moon add Pratricia/yaml12`

7. **CLI 增强**
   - 从 stdin 读取
   - 从文件读取
   - `--yaml` / `--json` 输出开关

## 不做

- 编辑器 / UI
- 网络服务
- 与现有 yaml 包的 API 兼容层
