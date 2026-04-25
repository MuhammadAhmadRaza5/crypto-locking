// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Test} from "../lib/forge-std/src/Test.sol";
import {CryptoLocking} from "../src/Crypto-Locking.sol";

contract MockERC20 {
    string public name = "Mock Token";
    string public symbol = "MOCK";
    uint8 public decimals = 18;
    uint256 public totalSupply;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    function mint(address to, uint256 amount) external {
        balanceOf[to] += amount;
        totalSupply += amount;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        uint256 balance = balanceOf[msg.sender];
        require(balance >= amount, "insufficient balance");

        unchecked {
            balanceOf[msg.sender] = balance - amount;
        }
        balanceOf[to] += amount;
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        uint256 allowed = allowance[from][msg.sender];
        require(allowed >= amount, "insufficient allowance");

        uint256 balance = balanceOf[from];
        require(balance >= amount, "insufficient balance");

        if (allowed != type(uint256).max) {
            allowance[from][msg.sender] = allowed - amount;
        }

        unchecked {
            balanceOf[from] = balance - amount;
        }
        balanceOf[to] += amount;
        return true;
    }
}

contract CryptoLockingTest is Test {
    CryptoLocking private cryptoLocking;
    MockERC20 private mockToken;

    address private user = address(0x1234);

    function setUp() external {
        cryptoLocking = new CryptoLocking();
        mockToken = new MockERC20();

        vm.deal(user, 10 ether);
        mockToken.mint(user, 1_000 ether);
    }

    function testLockAndUnlockEtherAfterTimeLock() external {
        uint256 amount = 1 ether;
        uint256 unlockTime = block.timestamp + 1 days;

        vm.startPrank(user);
        cryptoLocking.lockFunds{value: amount}(amount, unlockTime);
        vm.stopPrank();

        assertEq(cryptoLocking.getLockedFunds(user), amount);
        assertEq(cryptoLocking.getUnlockTime(user), unlockTime);

        vm.prank(user);
        vm.expectRevert("Funds are still locked");
        cryptoLocking.unlockFunds();

        vm.warp(unlockTime);

        uint256 balanceBefore = user.balance;
        vm.prank(user);
        cryptoLocking.unlockFunds();

        assertEq(cryptoLocking.getLockedFunds(user), 0);
        assertEq(user.balance, balanceBefore + amount);
    }

    function testLockAndUnlockTokenAfterTimeLock() external {
        uint256 amount = 250 ether;
        uint256 unlockTime = block.timestamp + 2 days;

        vm.startPrank(user);
        mockToken.approve(address(cryptoLocking), amount);
        cryptoLocking.lockTokenFunds(address(mockToken), amount, unlockTime);
        vm.stopPrank();

        assertEq(cryptoLocking.getLockedTokenFunds(user, address(mockToken)), amount);
        assertEq(cryptoLocking.getTokenUnlockTime(user, address(mockToken)), unlockTime);

        vm.prank(user);
        vm.expectRevert("Token funds are still locked");
        cryptoLocking.unlockTokenFunds(address(mockToken));

        vm.warp(unlockTime);

        uint256 tokenBalanceBefore = mockToken.balanceOf(user);
        vm.prank(user);
        cryptoLocking.unlockTokenFunds(address(mockToken));

        assertEq(cryptoLocking.getLockedTokenFunds(user, address(mockToken)), 0);
        assertEq(mockToken.balanceOf(user), tokenBalanceBefore + amount);
    }
}