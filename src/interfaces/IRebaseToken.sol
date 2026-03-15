//SPDX-License-Identifier: MIT

pragma solidity ^0.8.24;

interface IRebaseToken {
    error RebaseToken__InterestRateCanOnlyDecrease(
        uint256 previousInterestRate,
        uint256 newInterestRate
    );

    event InterestRateUpdated(uint256 newInterestRate);

    function grantMintAndBurnRole(address account) external;

    function setInterestRate(uint256 newInterestRate) external;

    function pricipleBalanceOf(address user) external view returns (uint256);

    function mint(
        address to,
        uint256 amount,
        uint256 userInterestRate
    ) external;

    function burn(address from, uint256 amount) external;

    function balanceOf(address user) external view returns (uint256);

    function transfer(address to, uint256 amount) external returns (bool);

    function transferFrom(
        address from,
        address to,
        uint256 amount
    ) external returns (bool);

    function getInterestRate() external view returns (uint256);

    function getUserInterestRate(address user) external view returns (uint256);
}
