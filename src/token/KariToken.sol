//SPDX-License-Identifier: MIT

pragma solidity ^0.8.18;

import {IERC20} from "./IERC20.sol";

/**
 * This is an ERC-20 standard token.
 * @title Kari Token
 * @author Southrays
 * @notice This is an ERC-20 token made for Karina.
 */

contract KariToken is IERC20 {

    ///////////////////////////////
    /////      Errors       //////
    /////////////////////////////
    error YouDoNotHaveEnoughKari();
    error InvalidAddress();
    error YouAreAlreadyTheOwner();
    error MustBeOwner();
    error MustBeMinter();
    

    //////////////////////////////////
    /////      Variables       //////
    ////////////////////////////////
    address public s_owner;
    mapping (address user => uint token) public s_balances;
    mapping (address owner => mapping (address spender => uint token)) private s_allowances;
    string public constant name = "KariToken";
    string public constant symbol = "KARI";
    uint8 public constant decimals = 18;
    uint256 private s_totalSupply;

    address public s_minter;



    ///////////////////////////////
    /////      Events       //////
    /////////////////////////////
    event Mint( address indexed user, uint256 indexed amount);
    event Burn( address indexed user, uint256 indexed amount);

    event Transfer(
        address indexed sender,
        address indexed receiver,
        uint256 indexed _amount
    );

    event Approval(
        address indexed owner,
        address indexed spender,
        uint256 indexed amount
    );
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);


    ////////////////////////////////////
    /////      Constructor       //////
    //////////////////////////////////
    constructor() {
        s_owner = msg.sender;
    }



    //////////////////////////////////
    /////      Modifiers       //////
    ////////////////////////////////
    modifier onlyOwner{
        if (msg.sender != s_owner) revert MustBeOwner();
        _;
    }

    modifier onlyMinter() {
    if (msg.sender != s_minter) revert MustBeMinter();
    _;
}



    ///////////////////////////////////////////
    /////      External Functions       //////
    /////////////////////////////////////////
    /**
     * This Function transfers token from one user to another.
     * This person who calls this function is the sender of the Kari Tokens.
     * this function ensures that the sender has the amount of Tokens they
       want to send.
     * When the transaction has been sent, the transaction event is then
       recorded.
     * @param _to This is who the Kari Tokens are being sent to.
     * @param _amount This is the Amount of Kari Tokens to be sent
     */
    function transfer(address _to, uint256 _amount) external override returns (bool) {
        if (_to == address(0)) revert InvalidAddress();
        if (s_balances[msg.sender] < _amount) { 
            revert YouDoNotHaveEnoughKari();
        }
        s_balances[msg.sender] -= _amount;
        s_balances[_to] += _amount;
        emit Transfer(msg.sender, _to, _amount);
        return true;
    }


    /**
     * This Function transfers token from one user to another.
     * This person who calls this function succesfully is the Spender who
     has been approved by a token holder to spend some of their tokens.
     * this function ensures that the user sending is allowed to send the
     amount of Tokens they are trying to send.
     * When the transaction has been sent, the transaction event is then
       recorded. 
     * @param _from this is the sender of the Kari Tokens.
     * @param _to This is who the Kari Tokens are being sent to.
     * @param _amount This is the Amount of Kari Tokens to be sent
     */
    function transferFrom(address _from, address _to, uint256 _amount) external override returns (bool) {
        if (_to == address(0) || _from == address(0)) revert InvalidAddress();
        if (s_balances[_from] < _amount || s_allowances[_from][msg.sender] < _amount) {
            revert YouDoNotHaveEnoughKari();
        }
        s_balances[_from] -= _amount;
        s_balances[_to] += _amount;
        s_allowances[_from][msg.sender] -= _amount;
        emit Transfer(_from, _to, _amount);
        return true;
    }


    /**
     * This function makes it possible for a token holder to allow another user
     (spender) to spend some of the token holder's token.
     * @param _spender This is the user who is being allowed by the token holder
     to spend some of their tokens.
     * @param _amount This is the amount the token holder allows the spender to
     be able to spend. 
     */
    function approve(address _spender, uint256 _amount) external override returns (bool) {
        if (_amount > s_balances[msg.sender]) revert YouDoNotHaveEnoughKari();
        s_allowances[msg.sender][_spender] = _amount;
        emit Approval(msg.sender, _spender, _amount);
        return true;
    }


    /**
     * This function helps the token holder to increase the amount of Kari tokens
     that the specific spender is able to use.
     * @param spender This is the user who is being allowed by the token holder
     to spend some of their tokens.
     * @param addedAmount This is the extra amount of Kari tokens being added to the previous
     allowed tokens that the spender is allowed to spend.
     */
    function increaseAllowance(address spender, uint256 addedAmount)external returns (bool) {
        if (addedAmount > s_balances[msg.sender]) revert YouDoNotHaveEnoughKari();
        if (spender == address(0)) revert InvalidAddress();

        s_allowances[msg.sender][spender] += addedAmount;
        emit Approval(msg.sender, spender, s_allowances[msg.sender][spender]);
        return true;
    }


    /**
     * This function helps the token holder to reduce the amount of Kari tokens
     that the specific spender is able to use.
     * @param spender This is the user who is being allowed by the token holder
     to spend some of their tokens.
     * @param subtractedAmount This is the amount of Kari tokens being removed from the
     previously allowed tokens that the spender was allowed to spend.
     */
    function decreaseAllowance(address spender, uint256 subtractedAmount) external returns (bool) {
        if (spender == address(0)) revert InvalidAddress();
        uint256 currentAllowance = s_allowances[msg.sender][spender];

        if (subtractedAmount > currentAllowance) {
            s_allowances[msg.sender][spender] = 0;
        } else {
            s_allowances[msg.sender][spender] = currentAllowance - subtractedAmount;
        }

        emit Approval(msg.sender, spender, s_allowances[msg.sender][spender]);
        return true;
    }

    /**
     * This fuction transfers the ownership of the contract.
     * This function can only be called by the current owner of
     the contract.
     * @param newOwner The adrress of the user who the ownership is
     being transferred to.
     */
    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert InvalidAddress();
        if (newOwner == s_owner) revert YouAreAlreadyTheOwner();
        emit OwnershipTransferred(s_owner, newOwner);
        s_owner = newOwner;
    }

    
    /**
     * This Function appoints the address that can handle minting and burning.
     * This Function can only be called by the owner.
     * @param minter The adress appointed to handle the minting and burning.
     */
    function setMinter(address minter) external onlyOwner {
        if (minter == address(this)) revert InvalidAddress();
        s_minter = minter;
    }


    /**
     * This function mints more Kari Tokens from the msg.sender.
     * Transaction events are stored when succesful.
     * @param amount The amount of Kari to be Minted.
     */
    function mint(address user, uint256 amount) external onlyMinter returns (bool) {
        if (user == address(0)) revert InvalidAddress();
        s_totalSupply += amount;
        s_balances[user] += amount;
        emit Mint(user, amount);
        emit Transfer(address(0), user, amount);
        return true;
    }


    /**
     * This function burns Kari Tokens from the msg.sender.
     * Transaction events are stored when succesful.
     * @param amount the amount of Kari to be burnt.
     */
    function burn(address user, uint256 amount) external onlyMinter returns (bool) {
        if (user == address(0)) revert InvalidAddress();
        if (s_balances[user] < amount) revert YouDoNotHaveEnoughKari();
        s_totalSupply -= amount;
        s_balances[user] -= amount;
        emit Burn(user, amount);
        emit Transfer(user, address(0), amount);
        return true;
    }




    //////////////////////////////////////////////
    /////      Pure & View Functions       //////
    ////////////////////////////////////////////
    /**
     * This function displays the overall supply of Kari Token.
     */
    function totalSupply() external view override returns (uint256) {
        return s_totalSupply;
    }

    /**
     * This Function displays how much Kari Token a user has.
     * @param user This is the wallet address of the user, we check to
       see how much Kari Token the user has.
     */
    function balanceOf(address user) external view override returns (uint256 balance) {
        return s_balances[user];
    }

    
    /**
     * @dev Returns the remaining number of tokens `spender` is allowed 
     * to spend on behalf of `owner` through {transferFrom}.
     * This is zero by default and changes when {approve} or 
     * {transferFrom} is called.
     * @param _owner The address of the token holder.
     * @param _spender The address of the spender.
     */
    function allowance(address _owner, address _spender) external view override returns (uint256) {
        return s_allowances[_owner][_spender];
    }
}