//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {MultiSigWallet} from "../../../src/multi-sig-funds-distribution/MultiSigWallet.sol";

contract ApproveRemoveOwner is Test {
    //////////////////////////////
    /////     Variables     /////
    ////////////////////////////
    MultiSigWallet multiSigWallet;
    address[] ownersList;
    address[] public s_sampleOwnersList;

    uint256 constant AMOUNT = 1 ether;
    uint256 constant DOUBLE_AMOUNT = 2 ether;
    uint256 constant RANDOM_TRANSACTION_INDEX = 1000;
    
    address owner1;
    address owner2;
    address owner3;
    address owner4;
    address owner5;
    address owner6;
    address owner7;
    address owner8;
    address user1;
    address user2;
    address user3;



    ////////////////////////////////
    /////     SetUp Tests     /////
    //////////////////////////////
    function setUp() public {
        owner1 = makeAddr("owner1");
        owner2 = makeAddr("owner2");
        owner3 = makeAddr("owner3");
        owner4 = makeAddr("owner4");
        owner5 = makeAddr("owner5");
        owner6 = makeAddr("owner6");
        owner7 = makeAddr("owner7");
        owner8 = makeAddr("owner8");

        user1 = makeAddr("user1");
        user2 = makeAddr("user2");
        user3 = makeAddr("user3");

        vm.deal(owner1, 10 ether);
        vm.deal(owner2, 10 ether);
        vm.deal(owner3, 10 ether);
        vm.deal(owner4, 10 ether);
        vm.deal(owner5, 10 ether);
        vm.deal(user1, 10 ether);

        ownersList = [owner1, owner2, owner3, owner4, owner5, owner6, owner7];
        multiSigWallet = new MultiSigWallet(ownersList);
    }



    ///////////////////////////////////////////////
    /////     Approve Remove Owner Tests     /////
    /////////////////////////////////////////////
    function testApproveRemoveOwner() public {
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner6);

        uint256 removeRequestIndex = multiSigWallet.s_removeOwnerRequestIndex();

        vm.prank(owner1);
        multiSigWallet.approveRemoveOwner(removeRequestIndex);

        MultiSigWallet.OwnersRequests memory s_requestRemoveOwners = multiSigWallet.getRemoveOwnerRequest(removeRequestIndex);

        assertEq(s_requestRemoveOwners.approvals, 1);
    }


    function testEmitApproveRemoveOwner() public {
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner6);

        uint256 removeRequestIndex = multiSigWallet.s_removeOwnerRequestIndex();

        vm.prank(owner1);
        vm.expectEmit(true, true, false, true);
        emit MultiSigWallet.approvedRemoveOwners(owner1, removeRequestIndex);
        multiSigWallet.approveRemoveOwner(removeRequestIndex);
    }


    function testMultipleOwnersApproveRemoveOwnerRequests() public {
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner6);

        uint256 removeRequestIndex = multiSigWallet.s_removeOwnerRequestIndex();

        vm.prank(owner1);
        multiSigWallet.approveRemoveOwner(removeRequestIndex);

        vm.prank(owner2);
        multiSigWallet.approveRemoveOwner(removeRequestIndex);

        MultiSigWallet.OwnersRequests memory s_requestRemoveOwners = multiSigWallet.getRemoveOwnerRequest(removeRequestIndex);
        bool isApproved1 = multiSigWallet.removalApprovedBy(owner1, removeRequestIndex);
        bool isApproved2 = multiSigWallet.removalApprovedBy(owner2, removeRequestIndex);

        assertEq(s_requestRemoveOwners.approvals, 2);
        assertTrue(isApproved1);
        assertTrue(isApproved2);
    }


    function testRevertApproveRemoveRequestIfOwnersWouldBeLessThanFive() public {
        //Removing owner7 makes the owners to be 6 in total.
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner7);
        uint256 removeRequestIndex1 = multiSigWallet.s_removeOwnerRequestIndex();
        for (uint256 i = 0; i < ownersList.length; i++) {
            vm.prank(ownersList[i]);
            multiSigWallet.approveRemoveOwner(removeRequestIndex1);
        }
        vm.prank(owner1);
        multiSigWallet.removeOwner(removeRequestIndex1);


        //Requesting to Remove owner5, but not approving.
        //This still Keeps the total owners at 6.
        //The use of this step is to avoid the revert in requestAddOwner().
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner5);
        uint256 removeRequestIndex2 = multiSigWallet.s_removeOwnerRequestIndex();

        s_sampleOwnersList = multiSigWallet.getOwners();

        //Removing owner6 makes the owners to be 5 in total.
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner6);
        uint256 removeRequestIndex3 = multiSigWallet.s_removeOwnerRequestIndex();

        for (uint256 i = 0; i < s_sampleOwnersList.length; i++) {
            vm.prank(s_sampleOwnersList[i]);
            multiSigWallet.approveRemoveOwner(removeRequestIndex3);
        }
        vm.prank(owner1);
        multiSigWallet.removeOwner(removeRequestIndex3);


        //Finally, Removing owner7 would make the owners to be 8 in total. but should revert..
        //The contract has a max of 7 owners, so approvaing it should revert..
        vm.prank(owner1);
        vm.expectRevert(MultiSigWallet.OwnersMustBeUpTo5.selector);
        multiSigWallet.approveRemoveOwner(removeRequestIndex2);
    }  


    function testRevertApproveRemoveRequestIfNonOwnerTriesToApprove() public {
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner6);

        uint256 removeRequestIndex = multiSigWallet.s_removeOwnerRequestIndex();

        vm.prank(user1);
        vm.expectRevert(MultiSigWallet.MustBeOwner.selector);
        multiSigWallet.approveRemoveOwner(removeRequestIndex);
    }


    function testRevertApproveRemoveIfRequestHasAlreadyBeenSent() public {
        vm.prank(owner1);
        multiSigWallet.requestRemoveOwner(owner7);
        uint256 removeRequestIndex = multiSigWallet.s_removeOwnerRequestIndex();

        vm.prank(owner1);
        multiSigWallet.approveRemoveOwner(removeRequestIndex);

        vm.prank(owner1);
        vm.expectRevert(MultiSigWallet.YouHaveAlreadyApproved.selector);
        multiSigWallet.approveRemoveOwner(removeRequestIndex);
    }
}