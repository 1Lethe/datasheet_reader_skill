#include "crc_config.h"

CRC_HandleTypeDef hcrc;

/**
 * @brief  CRC 外设初始化
 * @retval HAL_StatusTypeDef
 */
HAL_StatusTypeDef CRC_Init(void)
{
    hcrc.Instance = CRC;

    hcrc.Init.DefaultPolynomialUse    = CRC_USE_DEFAULT_POLYNOMIAL;
    hcrc.Init.DefaultInitValueUse     = CRC_USE_DEFAULT_INIT_VALUE;
    hcrc.Init.GeneratingPolynomial    = CRC_GENERATING_POLYNOMIAL;
    hcrc.Init.CRCLength               = CRC_POLY_LENGTH;
    hcrc.Init.InitValue               = CRC_INIT_VALUE;
    hcrc.Init.InputDataInversionMode  = CRC_INPUT_DATA_INVERSION;
    hcrc.Init.OutputDataInversionMode = CRC_OUTPUT_DATA_INVERSION;

    hcrc.InputDataFormat = CRC_INPUT_DATA_FORMAT;

    return HAL_CRC_Init(&hcrc);
}

/**
 * @brief  CRC MSP 初始化（HAL 回调，使能时钟）
 */
void HAL_CRC_MspInit(CRC_HandleTypeDef *hcrc_param)
{
    __HAL_RCC_CRC_CLK_ENABLE();
}

/**
 * @brief  CRC MSP 反初始化
 */
void HAL_CRC_MspDeInit(CRC_HandleTypeDef *hcrc_param)
{
    __HAL_RCC_CRC_CLK_DISABLE();
}

/**
 * @brief  计算一段数据的 CRC（从初始值开始）
 * @param  pData:  指向输入数据的指针
 * @param  length: 数据长度（单位取决于 CRC_INPUT_DATA_FORMAT）
 * @retval CRC 计算结果
 */
uint32_t CRC_Calculate(uint32_t *pData, uint32_t length)
{
    return HAL_CRC_Calculate(&hcrc, pData, length);
}

/**
 * @brief  累积计算 CRC（在上次结果基础上继续）
 * @param  pData:  指向输入数据的指针
 * @param  length: 数据长度
 * @retval CRC 计算结果
 */
uint32_t CRC_Accumulate(uint32_t *pData, uint32_t length)
{
    return HAL_CRC_Accumulate(&hcrc, pData, length);
}
