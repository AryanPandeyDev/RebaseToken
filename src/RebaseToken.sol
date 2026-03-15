//SPDX-License-Identifier: MIT

pragma solidity ^0.8.24;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";

/*
@title RebaseToken
@author Aryan Pandey
* @notice This is a cross-chain rebase token that incentivises users to deposit into a vault and gain interest in rewards.
* @notice The interest rate in the smart contract can only decrease 
* @notice Each will user will have their own interest rate that is the global interest rate at the time of depositing.
*/
contract RebaseToken is ERC20, Ownable, AccessControl {
    error RebaseToken__InterestRateCanOnlyDecrease(
        uint256 previousInterestRate,
        uint256 newInterestRate
    );

    uint256 private constant PRECISION_FACTOR = 1e18;
    bytes32 private constant MINT_AND_BURN_ROLE =
        keccak256("MINT_AND_BURN_ROLE");
    uint256 public s_interestRate = 5e10;
    mapping(address => uint256) private s_userInterestRates;
    mapping(address => uint256) private s_userLastUpdate;

    event InterestRateUpdated(uint256 newInterestRate);

    constructor() ERC20("Rebase Token", "RBT") Ownable(msg.sender) {}

    function grantMintAndBurnRole(address account) external onlyOwner {
        _grantRole(MINT_AND_BURN_ROLE, account);
    }

    function setInterestRate(uint256 newInterestRate) external onlyOwner {
        if (newInterestRate >= s_interestRate) {
            revert RebaseToken__InterestRateCanOnlyDecrease(
                s_interestRate,
                newInterestRate
            );
        }

        s_interestRate = newInterestRate;
        emit InterestRateUpdated(newInterestRate);
    }

    function pricipleBalanceOf(address user) external view returns (uint256) {
        return super.balanceOf(user);
    }

    function mint(
        address to,
        uint256 amount,
        uint256 userInterestRate
    ) external onlyRole(MINT_AND_BURN_ROLE) {
        _mintAccruedInterest(to);
        s_userInterestRates[to] = userInterestRate;
        _mint(to, amount);
    }

    function burn(
        address from,
        uint256 amount
    ) external onlyRole(MINT_AND_BURN_ROLE) {
        if (amount == type(uint256).max) {
            amount = balanceOf(from);
        }
        _mintAccruedInterest(from);
        _burn(from, amount);
    }

    function balanceOf(address user) public view override returns (uint256) {
        return
            (super.balanceOf(user) *
                _calculateUserAccumulatedInterestSinceLastUpdate(user)) /
            PRECISION_FACTOR;
    }

    function transfer(
        address to,
        uint256 amount
    ) public override returns (bool) {
        _mintAccruedInterest(msg.sender);
        _mintAccruedInterest(to);
        if (amount == type(uint256).max) {
            amount = balanceOf(msg.sender);
        }
        if (balanceOf(to) == 0) {
            s_userInterestRates[to] = s_userInterestRates[msg.sender];
        }
        return super.transfer(to, amount);
    }

    function principalBalanceOf(address _user) external view returns (uint256) {
        return super.balanceOf(_user);
    }

    function transferFrom(
        address from,
        address to,
        uint256 amount
    ) public override returns (bool) {
        _mintAccruedInterest(from);
        _mintAccruedInterest(to);
        if (amount == type(uint256).max) {
            amount = balanceOf(from);
        }
        if (balanceOf(to) == 0) {
            s_userInterestRates[to] = s_userInterestRates[from];
        }
        return super.transferFrom(from, to, amount);
    }

    function _calculateUserAccumulatedInterestSinceLastUpdate(
        address user
    ) internal view returns (uint256) {
        uint256 timeElapsed = block.timestamp - s_userLastUpdate[user];
        uint256 linerInterest = (PRECISION_FACTOR +
            (s_userInterestRates[user] * timeElapsed));

        return linerInterest;
    }

    function _mintAccruedInterest(address user) internal {
        uint256 previousBalance = super.balanceOf(user);
        uint256 currentBalance = balanceOf(user);
        uint256 interestIncrease = currentBalance - previousBalance;
        s_userLastUpdate[user] = block.timestamp;
        _mint(user, interestIncrease);
    }

    function getInterestRate() external view returns (uint256) {
        return s_interestRate;
    }

    function getUserInterestRate(address user) external view returns (uint256) {
        return s_userInterestRates[user];
    }
}
