//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;
import {Test} from "forge-std/Test.sol";
import {KariToken} from "../../src/token/KariToken.sol";

contract KariTokenTests is Test {
    //////////////////////////////////
    /////      Variables       //////
    ////////////////////////////////
    KariToken public kariToken;
    address owner;
    address minter;
    address user1;
    address user2;
    address user3;

    uint256 public constant DECIMALS = 18;
    uint256 public constant AMOUNT = 100;
    uint256 public constant DOUBLE_AMOUNT = 200;



    ///////////////////////////////
    /////      Set Up       //////
    /////////////////////////////
    function setUp() public {
        owner = makeAddr("owner");
        vm.deal(owner, 10 ether);

        vm.prank(owner);
        kariToken = new KariToken();

        minter = makeAddr("minter");
        user1 = makeAddr("user1");
        user2 = makeAddr("user2");
        user3 = makeAddr("user3");
    }

    /////////////////////////////////////////
    /////      Constructor Test       //////
    ///////////////////////////////////////
    function testInitialSetUp() public view {
        assertEq(kariToken.name(), "KariToken");
        assertEq(kariToken.symbol(), "KARI");
        assertEq(kariToken.decimals(), DECIMALS);
        assertEq(kariToken.s_owner(), owner);
    }

    ///////////////////////////////////////
    /////      Transfer Tests       //////
    /////////////////////////////////////
    function testTransfer() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, AMOUNT);

        uint256 receiverTokenBalance = kariToken.balanceOf(user1);

        assertEq(receiverTokenBalance, AMOUNT);
    }


    function testTransferUpdatesUsersBalances() public {
        uint256 initialTotalBalance = kariToken.totalSupply();
        uint256 initialRecieverBalance = kariToken.s_balances(user1);
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, AMOUNT);

        uint256 finalTotalBalance = kariToken.totalSupply();
        uint256 finalReceiverBalance = kariToken.s_balances(user1);

        assertEq(finalTotalBalance, initialTotalBalance + AMOUNT);
        assertEq(finalReceiverBalance, initialRecieverBalance + AMOUNT);
    }


    function testRevertIfUserDoesNotHaveEnoughTokens() public {
        vm.prank(user2);
        vm.expectRevert(KariToken.YouDoNotHaveEnoughKari.selector);
        kariToken.transfer(user1, AMOUNT);
    }


    function testRevertIfTransferIsToZeroAddress() public {
        vm.prank(owner);
        vm.expectRevert(KariToken.InvalidAddress.selector);
        kariToken.transfer(address(0), AMOUNT);
    }


    function testEmitTransfer() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, AMOUNT);

        vm.prank(user1);
        vm.expectEmit(true, true, true, true, address(kariToken));
        emit KariToken.Transfer(user1, user2, AMOUNT);
        kariToken.transfer(user2, AMOUNT);
    }



    // ///////////////////////////////////////////
    // /////      TransferFrom Tests       //////
    // /////////////////////////////////////////
    function testTransferFrom() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, DOUBLE_AMOUNT);

        vm.prank(user1);
        kariToken.approve(user2, AMOUNT);

        vm.prank(user2);
        kariToken.transferFrom(user1, user3, AMOUNT);

        uint256 user3Balance = kariToken.balanceOf(user3);

        assertEq(user3Balance, AMOUNT);
    }


    function testTransferFromUpdatesBalances() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, DOUBLE_AMOUNT);

        vm.prank(user1);
        kariToken.approve(user2, AMOUNT);

        uint256 initialSenderBalance = kariToken.balanceOf(user1);
        uint256 initialRecieverBalance = kariToken.balanceOf(user3);

        vm.prank(user2);
        kariToken.transferFrom(user1, user3, AMOUNT);

        uint256 finalSenderBalance = kariToken.balanceOf(user1);
        uint256 finalReceiverBalance = kariToken.balanceOf(user3);

        assertEq(finalSenderBalance, initialSenderBalance - AMOUNT);
        assertEq(finalReceiverBalance, initialRecieverBalance + AMOUNT);
    }


    function testTransferFromEmitsEvent() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, DOUBLE_AMOUNT);

        vm.prank(user1);
        kariToken.approve(user2, AMOUNT);

        vm.prank(user2);
        vm.expectEmit(true, true, true, true);
        emit KariToken.Transfer(user1, user3, AMOUNT);
        kariToken.transferFrom(user1, user3, AMOUNT);
    }


    function testRevertIfZeroAddressIsPut() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, DOUBLE_AMOUNT);

        vm.prank(user1);
        kariToken.approve(user2, AMOUNT);

        vm.prank(user2);
        vm.expectRevert(KariToken.InvalidAddress.selector);
        kariToken.transferFrom(user1, address(0), AMOUNT);
    }


    function testRevertIfSpenderIsNotApproved() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, DOUBLE_AMOUNT);

        vm.prank(user2);
        vm.expectRevert(KariToken.YouDoNotHaveEnoughKari.selector);
        kariToken.transferFrom(user1, user3, AMOUNT);
    }


    function testRevertIfSpenderSpendsMoreThanTheyAreAllowed() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, DOUBLE_AMOUNT);

        vm.prank(user1);
        kariToken.approve(user2, AMOUNT);

        vm.prank(user2);
        vm.expectRevert(KariToken.YouDoNotHaveEnoughKari.selector);
        kariToken.transferFrom(user1, user3, DOUBLE_AMOUNT);
    }




    // //////////////////////////////////////
    // /////      Approve Tests       //////
    // ////////////////////////////////////
    function testApprove() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, AMOUNT);

        vm.prank(user1);
        kariToken.approve(user2, AMOUNT);

        uint256 allowedSpend = kariToken.allowance(user1, user2);

        assertEq(allowedSpend, AMOUNT);
    }


    function testApproveUpdatesAllowances() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, AMOUNT);

        uint256 initialSpenderAllowance = kariToken.allowance(user1, user2);

        vm.prank(user1);
        kariToken.approve(user2, AMOUNT);

        uint256 currentSpenderAllowance = kariToken.allowance(user1, user2);

        assertEq(currentSpenderAllowance, initialSpenderAllowance + AMOUNT);
    }


    function testApproveEmitsEvent() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, AMOUNT);

        vm.prank(user1);
        vm.expectEmit(true, true, true, true);
        emit KariToken.Approval(user1, user2, AMOUNT);
        kariToken.approve(user2, AMOUNT);
    }


    function testRevertIfTokenHolderApprovesMoreEthThanTheyHave() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, AMOUNT);

        vm.prank(user1);
        vm.expectRevert(KariToken.YouDoNotHaveEnoughKari.selector);
        kariToken.approve(user2, DOUBLE_AMOUNT);
    }



    // /////////////////////////////////////////////////
    // /////      Increase Allowance Tests       //////
    // ///////////////////////////////////////////////
    function testIncreaseAllowance() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, DOUBLE_AMOUNT);

        vm.prank(user1);
        kariToken.approve(user2, AMOUNT);

        uint256 initialSpenderAllowance = kariToken.allowance(user1, user2);

        vm.prank(user1);
        kariToken.increaseAllowance(user2, AMOUNT);

        uint256 currentSpenderAllowance = kariToken.allowance(user1, user2);
        
        assertEq(currentSpenderAllowance, initialSpenderAllowance + AMOUNT);
    }


    function testEmitIncreaseAllowance() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, DOUBLE_AMOUNT);

        vm.prank(user1);
        kariToken.approve(user2, AMOUNT);

        uint256 initialSpenderAllowance = kariToken.allowance(user1, user2);

        vm.prank(user1);
        vm.expectEmit(true, true, true, true);
        emit KariToken.Approval(user1, user2, initialSpenderAllowance + AMOUNT);
        kariToken.increaseAllowance(user2, AMOUNT);
    }


    function testRevertIfAllowanceOfZeroAddressIsIncreased() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, DOUBLE_AMOUNT);

        vm.prank(user1);
        vm.expectRevert(KariToken.InvalidAddress.selector);
        kariToken.increaseAllowance(address(0), AMOUNT);
    }


    function testRevertIfTokenHolderDoesNotHaveEnoughEth() public {
        vm.prank(user1);
        vm.expectRevert(KariToken.YouDoNotHaveEnoughKari.selector);
        kariToken.increaseAllowance(address(0), AMOUNT);
    }

    // /////////////////////////////////////////////////
    // /////      Decrease Allowance Tests       //////
    // ///////////////////////////////////////////////
    function testDecreaseAllowance() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, DOUBLE_AMOUNT);

        vm.prank(user1);
        kariToken.approve(user2, DOUBLE_AMOUNT);

        uint256 initialSpenderAllowance = kariToken.allowance(user1, user2);

        vm.prank(user1);
        kariToken.decreaseAllowance(user2, AMOUNT);

        uint256 currentSpenderAllowance = kariToken.allowance(user1, user2);

        assertEq(currentSpenderAllowance, initialSpenderAllowance - AMOUNT);
    }


    function testEmitDecreasedAllowance() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, DOUBLE_AMOUNT);

        vm.prank(user1);
        kariToken.approve(user2, DOUBLE_AMOUNT);

        vm.prank(user1);
        vm.expectEmit(true, true, true, true);
        emit KariToken.Approval(user1, user2, AMOUNT);
        kariToken.decreaseAllowance(user2, AMOUNT);
    }


    function testRevertIfAllowanceOfZeroAddressIsDecreased() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, DOUBLE_AMOUNT);

        vm.prank(user1);
        kariToken.approve(user2, DOUBLE_AMOUNT);

        vm.prank(user1);
        vm.expectRevert(KariToken.InvalidAddress.selector);
        kariToken.decreaseAllowance(address(0), AMOUNT);
    }




    // /////////////////////////////////////////////////
    // /////      Transfer Ownership Tests       //////
    // ///////////////////////////////////////////////
    function testTransferOwnership() public {
        vm.prank(owner);
        kariToken.transferOwnership(user1);

        address currentOwner = kariToken.s_owner();

        assertEq(currentOwner, user1);
    }


    function testEmitTransferOwnership() public {
        vm.prank(owner);
        vm.expectEmit(true, true, false, true);
        emit KariToken.OwnershipTransferred(owner, user1);
        kariToken.transferOwnership(user1);
    }


    function testRevertIfOwnershipTransferIsToZeroAddress() public {
        vm.prank(owner);
        vm.expectRevert(KariToken.InvalidAddress.selector);
        kariToken.transferOwnership(address(0));
    }


    function testRevertIfOwnerTransfersOwnershipToThemselves() public {
        vm.prank(owner);
        vm.expectRevert(KariToken.YouAreAlreadyTheOwner.selector);
        kariToken.transferOwnership(owner);
    }


    function testRevertIfUserIsNotTheOwner() public {
        vm.prank(user1);
        vm.expectRevert(KariToken.MustBeOwner.selector);
        kariToken.transferOwnership(user2);
    }




    ///////////////////////////////////////////
    ///////      Set Minter Tests       //////
    /////////////////////////////////////////
    function testSetMinter() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        address currentMinter = kariToken.s_minter();

        assertEq(currentMinter, minter);
    }

    function testRevertIfNonOwnerTriesToSetMinter() public {
        vm.prank(user1);
        vm.expectRevert(KariToken.MustBeOwner.selector);
        kariToken.setMinter(minter);
    }

    function testRevertSetMinterIfKariTokenAddressIsSet() public {
        vm.prank(owner);
        vm.expectRevert(KariToken.InvalidAddress.selector);
        kariToken.setMinter(address(kariToken));
    }


    // ///////////////////////////////////
    // /////      Mint Tests       //////
    // /////////////////////////////////
    function testMint() public {
        uint256 previousTotalSupply = kariToken.totalSupply();
        uint256 previousUserBalance = kariToken.balanceOf(user1);

        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, AMOUNT);

        uint256 currentTotalSupply = kariToken.totalSupply();
        uint256 currentUserBalance = kariToken.balanceOf(user1);

        assertEq(currentTotalSupply, previousTotalSupply + AMOUNT);
        assertEq(currentUserBalance, previousUserBalance + AMOUNT);
    }


    function testEmitMint() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        vm.expectEmit(true, true, false, true);
        emit KariToken.Mint(user1, AMOUNT);
        kariToken.mint(user1, AMOUNT);
    }


    function testEmitMintTransfer() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        vm.expectEmit(true, true, true, true);
        emit KariToken.Transfer(address(0), user1, AMOUNT);
        kariToken.mint(user1, AMOUNT);
    }


    function testRevertIfNonMinterTriesToMint() public {
        vm.prank(user1);
        vm.expectRevert(KariToken.MustBeMinter.selector);
        kariToken.mint(user2, AMOUNT);
    }




    // ///////////////////////////////////
    // /////      Burn Tests       //////
    // /////////////////////////////////
    function testBurn() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, DOUBLE_AMOUNT);

        uint256 previousTotalSupply = kariToken.totalSupply();
        uint256 previousUserBalance = kariToken.balanceOf(user1);

        vm.prank(minter);
        kariToken.burn(user1, AMOUNT);

        uint256 currentTotalSupply = kariToken.totalSupply();
        uint256 currentUserBalance = kariToken.balanceOf(user1);

        assertEq(currentTotalSupply, previousTotalSupply - AMOUNT);
        assertEq(currentUserBalance, previousUserBalance - AMOUNT);
    }


    function testEmitBurn() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, DOUBLE_AMOUNT);

        vm.prank(minter);
        vm.expectEmit(true, true, false, true);
        emit KariToken.Burn(user1, AMOUNT);
        kariToken.burn(user1, AMOUNT);
    }


    function testEmitBurnTransfer() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, DOUBLE_AMOUNT);

        vm.prank(minter);
        vm.expectEmit(true, true, true, true);
        emit KariToken.Transfer(user1, address(0), AMOUNT);
        kariToken.burn(user1, AMOUNT);
    }

    function testRevertIfNonMinterTriesToBurn() public {
        vm.prank(user1);
        vm.expectRevert(KariToken.MustBeMinter.selector);
        kariToken.burn(user2, AMOUNT);
    }




    // //////////////////////////////////////////
    // /////      Pure & View Tests       //////
    // ////////////////////////////////////////

    // ///////////////////////////////////////////
    // /////      Total Supply Tests       //////
    // /////////////////////////////////////////
    function testTotalSupply() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, AMOUNT);

        vm.prank(minter);
        kariToken.mint(user2, DOUBLE_AMOUNT);

        uint256 user1Balance = kariToken.balanceOf(user1);
        uint256 user2Balance = kariToken.balanceOf(user2);
        uint256 totalUsersBalance = user1Balance + user2Balance;
        uint256 totalSupply = kariToken.totalSupply();

        assertEq(totalSupply, totalUsersBalance);
    }

    // /////////////////////////////////////////
    // /////      BalanceOf Tests       //////
    // ///////////////////////////////////////
    function testBalanceOf() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, AMOUNT);

        uint256 user1Balance = kariToken.balanceOf(user1);

        assertEq(user1Balance, AMOUNT);
    }

    ////////////////////////////////////////
    /////      Allowance Tests       //////
    //////////////////////////////////////
    function testAllowance() public {
        vm.prank(owner);
        kariToken.setMinter(minter);

        vm.prank(minter);
        kariToken.mint(user1, AMOUNT);

        vm.prank(user1);
        kariToken.approve(user2, AMOUNT);

        uint256 allowance = kariToken.allowance(user1, user2);

        assertEq(allowance, AMOUNT);
    }
}