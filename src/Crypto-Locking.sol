// SPDX-License-Identifier: MIT

pragma solidity ^0.8.0;

import {IERC20} from "../lib/forge-std/src/interfaces/IERC20.sol";

contract CryptoLocking {
    mapping(address => uint256) private lockedFunds;
    mapping(address => uint256) private unlockTimes;
    mapping(address => mapping(address => uint256)) private lockedTokenFunds;
    mapping(address => mapping(address => uint256)) private tokenUnlockTimes;

    event FundsLocked(address indexed user, uint256 amount, uint256 unlockTime);
    event FundsUnlocked(address indexed user, uint256 amount);
    event TokenFundsLocked(address indexed user, address indexed token, uint256 amount, uint256 unlockTime);
    event TokenFundsUnlocked(address indexed user, address indexed token, uint256 amount);

    function lockFunds(uint256 _amount, uint256 _unlockTime) external payable {
        require(msg.value == _amount, "Incorrect amount sent");
        require(_unlockTime > block.timestamp, "Unlock time must be in the future");

        lockedFunds[msg.sender] += _amount;
        uint256 currentUnlock = unlockTimes[msg.sender];
        if (currentUnlock == 0) {
            unlockTimes[msg.sender] = _unlockTime;
        } else {
            // only extend lock, never shorten it
            unlockTimes[msg.sender] = _unlockTime > currentUnlock ? _unlockTime : currentUnlock;
        }

        emit FundsLocked(msg.sender, _amount, unlockTimes[msg.sender]);
    }

    function unlockFunds() external {
        require(block.timestamp >= unlockTimes[msg.sender], "Funds are still locked");
        uint256 amount = lockedFunds[msg.sender];
        require(amount > 0, "No funds to unlock");

        lockedFunds[msg.sender] = 0;
        (bool success, ) = payable(msg.sender).call{value: amount}("");
        require(success, "Ether transfer failed");

        emit FundsUnlocked(msg.sender, amount);
    }

    function withDrawLockedFunds(uint256 _amount) external {
        require(block.timestamp >= unlockTimes[msg.sender], "Funds are still locked");
        require(lockedFunds[msg.sender] >= _amount, "Not enough locked funds");

        lockedFunds[msg.sender] -= _amount;
        (bool success, ) = payable(msg.sender).call{value: _amount}("");
        require(success, "Ether transfer failed");

        emit FundsUnlocked(msg.sender, _amount);
    }

    function lockTokenFunds(address _token, uint256 _amount, uint256 _unlockTime) external {
        require(_token != address(0), "Invalid token");
        require(_amount > 0, "Amount must be greater than zero");
        require(_unlockTime > block.timestamp, "Unlock time must be in the future");
        require(IERC20(_token).transferFrom(msg.sender, address(this), _amount), "Token transfer failed");

        lockedTokenFunds[msg.sender][_token] += _amount;

        uint256 currentUnlock = tokenUnlockTimes[msg.sender][_token];
        if (currentUnlock == 0) {
            tokenUnlockTimes[msg.sender][_token] = _unlockTime;
        } else {
            // only extend lock, never shorten it
            tokenUnlockTimes[msg.sender][_token] = _unlockTime > currentUnlock ? _unlockTime : currentUnlock;
        }

        emit TokenFundsLocked(msg.sender, _token, _amount, tokenUnlockTimes[msg.sender][_token]);
    }

    function unlockTokenFunds(address _token) external {
        require(_token != address(0), "Invalid token");
        require(block.timestamp >= tokenUnlockTimes[msg.sender][_token], "Token funds are still locked");

        uint256 amount = lockedTokenFunds[msg.sender][_token];
        require(amount > 0, "No token funds to unlock");

        lockedTokenFunds[msg.sender][_token] = 0;
        require(IERC20(_token).transfer(msg.sender, amount), "Token transfer failed");

        emit TokenFundsUnlocked(msg.sender, _token, amount);
    }

    function withDrawLockedTokenFunds(address _token, uint256 _amount) external {
        require(_token != address(0), "Invalid token");
        require(block.timestamp >= tokenUnlockTimes[msg.sender][_token], "Token funds are still locked");
        require(lockedTokenFunds[msg.sender][_token] >= _amount, "Not enough locked token funds");

        lockedTokenFunds[msg.sender][_token] -= _amount;
        require(IERC20(_token).transfer(msg.sender, _amount), "Token transfer failed");

        emit TokenFundsUnlocked(msg.sender, _token, _amount);
    }

    function getLockedFunds(address _user) external view returns (uint256) {
        return lockedFunds[_user];
    }

    function getUnlockTime(address _user) external view returns (uint256) {
        return unlockTimes[_user];
    }
    
    function getLockedTokenFunds(address _user, address _token) external view returns (uint256) {
        return lockedTokenFunds[_user][_token];
    }

    function getTokenUnlockTime(address _user, address _token) external view returns (uint256) {
        return tokenUnlockTimes[_user][_token];
    }
}
