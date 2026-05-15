#ifndef __CRC_CONFIG_H
#define __CRC_CONFIG_H

#include "stm32h7xx_hal.h"

/* ============================================================================
 * CRC 配置宏定义
 *
 * CRC 外设功能说明：
 * CRC（循环冗余校验）计算单元是一个硬件加速器，用于从 8/16/32 位数据中
 * 生成 CRC 校验码。典型用途包括：
 *   - 验证数据传输完整性（通信协议）
 *   - 验证 Flash 存储内容完整性（功能安全）
 *   - 运行时软件签名校验
 *
 * 硬件特性：
 *   - 支持 7/8/16/32 位可编程多项式
 *   - 可编程初始值
 *   - 输入/输出数据位序反转
 *   - 32 位数据计算仅需 4 个 AHB 时钟周期
 *   - 内置输入缓冲器，无需等待即可连续写入
 *
 * 来源: rm0433...pdf, 21 循环冗余校验计算单元 (CRC), p.683-689
 * 来源: um2217...pdf, 14 HAL CRC Generic Driver, p.203-209
 * ============================================================================ */

/* --- 多项式选择 --- */
/* DEFAULT_POLYNOMIAL_ENABLE:  使用默认 CRC-32 以太网多项式 0x04C11DB7 */
/* DEFAULT_POLYNOMIAL_DISABLE: 使用自定义多项式（需设置 CRC_GENERATING_POLYNOMIAL 和 CRC_POLY_LENGTH） */
#define CRC_USE_DEFAULT_POLYNOMIAL      DEFAULT_POLYNOMIAL_ENABLE

/* 自定义多项式（仅当 CRC_USE_DEFAULT_POLYNOMIAL == DEFAULT_POLYNOMIAL_DISABLE 时生效） */
/* 示例: CRC-16/CCITT = 0x1021, CRC-8 = 0x07 */
#define CRC_GENERATING_POLYNOMIAL       0x04C11DB7U

/* 多项式长度: CRC_POLYLENGTH_32B / CRC_POLYLENGTH_16B / CRC_POLYLENGTH_8B / CRC_POLYLENGTH_7B */
#define CRC_POLY_LENGTH                 CRC_POLYLENGTH_32B

/* --- 初始值选择 --- */
/* DEFAULT_INIT_VALUE_ENABLE:  使用默认初始值 0xFFFFFFFF */
/* DEFAULT_INIT_VALUE_DISABLE: 使用自定义初始值（需设置 CRC_INIT_VALUE） */
#define CRC_USE_DEFAULT_INIT_VALUE      DEFAULT_INIT_VALUE_ENABLE

/* 自定义初始值（仅当 CRC_USE_DEFAULT_INIT_VALUE == DEFAULT_INIT_VALUE_DISABLE 时生效） */
#define CRC_INIT_VALUE                  0xFFFFFFFFU

/* --- 输入数据格式 --- */
/* CRC_INPUTDATA_FORMAT_BYTES:     输入为字节流 */
/* CRC_INPUTDATA_FORMAT_HALFWORDS: 输入为半字流 */
/* CRC_INPUTDATA_FORMAT_WORDS:     输入为字流（建议，效率最高） */
#define CRC_INPUT_DATA_FORMAT           CRC_INPUTDATA_FORMAT_WORDS

/* --- 输入数据位序反转 --- */
/* CRC_INPUTDATA_INVERSION_NONE:     不反转 */
/* CRC_INPUTDATA_INVERSION_BYTE:     按字节反转 */
/* CRC_INPUTDATA_INVERSION_HALFWORD: 按半字反转 */
/* CRC_INPUTDATA_INVERSION_WORD:     按字反转 */
#define CRC_INPUT_DATA_INVERSION        CRC_INPUTDATA_INVERSION_NONE

/* --- 输出数据位序反转 --- */
/* CRC_OUTPUTDATA_INVERSION_DISABLE: 不反转（建议） */
/* CRC_OUTPUTDATA_INVERSION_ENABLE:  按位反转输出 */
#define CRC_OUTPUT_DATA_INVERSION       CRC_OUTPUTDATA_INVERSION_DISABLE

/* ============================================================================ */

extern CRC_HandleTypeDef hcrc;

HAL_StatusTypeDef CRC_Init(void);
uint32_t CRC_Calculate(uint32_t *pData, uint32_t length);
uint32_t CRC_Accumulate(uint32_t *pData, uint32_t length);

#endif /* __CRC_CONFIG_H */
