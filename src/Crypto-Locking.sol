// SPDX-License-Identifier: MIT

pragma solidity ^0.8.0;

contract CryptoLocking {
    mapping(address => uint256) private lockedFunds;
    mapping(address => uint256) private unlockTimes;

    event FundsLocked(address indexed user, uint256 amount, uint256 unlockTime);
    event FundsUnlocked(address indexed user, uint256 amount);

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
        payable(msg.sender).transfer(amount);

        emit FundsUnlocked(msg.sender, amount);
    }

    function withDrawLockedFunds(uint256 _amount) external {
        require(block.timestamp >= unlockTimes[msg.sender], "Funds are still locked");
        require(lockedFunds[msg.sender] >= _amount, "Not enough locked funds");

        lockedFunds[msg.sender] -= _amount;
        payable(msg.sender).transfer(_amount);

        emit FundsUnlocked(msg.sender, _amount);
    }

    function getLockedFunds(address _user) external view returns (uint256) {
        return lockedFunds[_user];
    }

    function getUnlockTime(address _user) external view returns (uint256) {
        return unlockTimes[_user];
    }
}