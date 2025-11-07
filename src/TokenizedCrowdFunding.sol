//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {KariToken} from "./token/KariToken.sol";
import {ReentrancyGuard} from "../lib/openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol";


/**
 * This is a contract where users can contrubute Eth towards a
 Funding goal.
 * When users contibute Eth, they receive the equivallent
 of that value contributed in Tokens.
 * If the Funding goal is reached within the allocated time, the
 eth is then transferred to a wallet/contract that handles the 
 utility of the funds.
 * @title Tokenized CrowdFunding
 * @author Southrays
 * @notice This Crowd funding contract transfers Tokens to users who
 funds it.
 */
contract TokenizedCrowdFunding is ReentrancyGuard {

    ///////////////////////////
    /////     Errors     /////
    /////////////////////////
    error SendMoreEth();
    error MustBeMultiSigWallet();
    error FundsHaveAlreadyBeenReleased();
    error TransactionFailed();
    error InsufficientTokens();
    error YouHaveNoTokens();
    error FundingIsStillOngoing();
    error FundingHasClosed();
    error FundingGoalWasNotReached();
    error FundingGoalHasBeenReached();


    ///////////////////////////
    /////     Events     /////
    /////////////////////////
    event FundedEth(address indexed sender, uint256 indexed amount);
    event RewardedTokens(address indexed receiver, uint256 indexed amount);
    event TransferredTokens(address indexed sender, address indexed receiver, uint256 indexed amount);
    event ReleasedFunds(address indexed to, uint256 indexed amount);
    event Refunded(address indexed owner, uint256 indexed amount);

    
    //////////////////////////////
    /////     Variables     /////
    ////////////////////////////
    KariToken private immutable i_token;
    address private immutable i_fundsDistributionWallet;

    uint256 public constant FUNDING_GOAL = 100 ether;
    uint256 public constant FUNDING_DURATION = 30 days;
    uint256 public immutable i_fundingStartTime;
    uint256 public immutable i_fundingDeadline;

    uint256 public s_totalFunded;
    bool public s_fundingGoalReached = false;
    bool public s_fundsReleased = false;


    ////////////////////////////////
    /////     Constructor     /////
    //////////////////////////////
    constructor(address _tokenAddress, address _fundsDistributionWallet) {
        i_token = KariToken(_tokenAddress);
        i_fundsDistributionWallet = _fundsDistributionWallet;
        i_fundingStartTime = block.timestamp;
        i_fundingDeadline = i_fundingStartTime + FUNDING_DURATION;
    }
    

    /////////////////////////////
    /////     Recieive     /////
    ///////////////////////////
    receive() external payable {
        fund();
    }


    /////////////////////////////
    /////     Fallback     /////
    ///////////////////////////
    fallback() external payable {
        fund();
    }


    /////////////////////////////////////
    /////     Public Functions     /////
    ///////////////////////////////////
    /**
     * This is the function that allows the users to join the
     Crowd Funding.
     * It Ensures that the user has sufficient Eth to send.
     * It checks if the Funding Goal has been met before allowing
     the user to fund.
     * If the transaction is successful, it sends the user Tokens
     equivallent to the Eth amount the user sent.
     * The transaction is then recorded.
     */
    function fund() public payable {
        if (msg.value == 0) revert SendMoreEth();
        if (s_fundingGoalReached) revert FundingGoalHasBeenReached();
        if (block.timestamp > i_fundingDeadline) revert FundingHasClosed();

        s_totalFunded += msg.value;
        i_token.mint(msg.sender, msg.value);
        emit FundedEth(msg.sender, msg.value);
        emit RewardedTokens(msg.sender, msg.value);
        if (address(this).balance >= FUNDING_GOAL) {
            s_fundingGoalReached = true;
        }
    }


    ///////////////////////////////////////
    /////     External Functions     /////
    /////////////////////////////////////
    /**
     * This is the function that puts an end to the Crowd Funding.
     * It ensures the funding goal has been reached before the deadline.
     * It then transfers all the Eth that has been contributed by the
     funders to the Funds Distribution Wallet.
     */
    function releaseFunds() external nonReentrant returns (bool) {
        if (s_fundsReleased) revert FundsHaveAlreadyBeenReleased();
        uint256 balance = address(this).balance;
        if (balance < FUNDING_GOAL) revert FundingGoalWasNotReached();

        s_fundsReleased = true;
        (bool success,) = payable(i_fundsDistributionWallet).call{value: balance}("");
        if (!success) revert TransactionFailed();
        emit ReleasedFunds(i_fundsDistributionWallet, balance);
        return success;
    }

    /**
     * This is the refund function, it can only be successful
     when the transaction goal was not met before the deadline.
     * It allows only users who funded before the funding Deadline
     to be able to withdraw the Eth equivalent of the Tokens
     they have when the funding ends.
     * If the refund transaction is successful, it is recorded.
     */
    function refund() external nonReentrant returns (bool) {
        uint256 balance = i_token.balanceOf(msg.sender);
        if (balance == 0) revert YouHaveNoTokens();
        if (block.timestamp < i_fundingDeadline) revert FundingIsStillOngoing();
        if (s_fundsReleased) revert FundsHaveAlreadyBeenReleased();
        
        i_token.burn(msg.sender, balance);
        (bool success,) = payable(msg.sender).call{value: balance}("");
        if (!success) revert TransactionFailed();
        emit Refunded(msg.sender, balance);
        return success;
    }



    ////////////////////////////////////////////
    //////     Pure & View Functions     //////
    //////////////////////////////////////////
    /**
     * This view function displays how much Eth has been raised by
     * all the funders.
     */
    function totalFunds() external view returns(uint256) {
        return s_totalFunded;
    }


    /**
     * This view function displays how much Eth is needed to reach
       the Crowd Funding goal.
     */
    function requiredFunds() external view returns(uint256) {
        if (s_totalFunded >= FUNDING_GOAL) return 0;
        return FUNDING_GOAL - s_totalFunded;
    }


    /**
     * This view function displays how much time is left before
     the Crowd Funding ends
     */
    function timeLeft() external view returns(uint256) {
        if (block.timestamp > i_fundingDeadline) return 0;
        return i_fundingDeadline - block.timestamp;
    }
}