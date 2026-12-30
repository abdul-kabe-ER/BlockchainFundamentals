// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title BlockchainDemo
/// @author Kabeer
/// @notice Blockchain ke bunyadi concepts (block, hash, previous hash, nonce,
///         proof-of-work mining aur chain verification) ko Solidity mein
///         chhote se demo ke tor par dikhata hai.
/// @dev Patrick Collins style: custom errors, events, NatSpec, saaf structure.
///      Yeh asal blockchain nahi hai — asal chain mein har node apni copy
///      rakhta hai aur consensus se faisla hota hai. Yahan hum sirf ek
///      contract ke andar blocks ki list bana kar wohi ideas practice karte hain.
contract BlockchainDemo {
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/
    error BlockchainDemo__InvalidIndex(uint256 index, uint256 chainLength);
    error BlockchainDemo__EmptyData();

    /*//////////////////////////////////////////////////////////////
                                 TYPES
    //////////////////////////////////////////////////////////////*/
    /// @notice Ek block ki tamam maloomat.
    /// @param index Chain mein block ka number (genesis = 0).
    /// @param timestamp Block banne ka waqt (block.timestamp).
    /// @param data Block mein rakhi gayi maloomat (asal chain mein transactions hoti hain).
    /// @param previousHash Pichhle block ka hash — yehi chain ko jodta hai.
    /// @param hash Is block ka apna hash, jo tamam fields se banta hai.
    /// @param nonce Woh number jo mining ke doran badal badal kar try kiya jata hai
    ///        taake hash difficulty ki shart poori kare.
    struct Block {
        uint256 index;
        uint256 timestamp;
        string data;
        bytes32 previousHash;
        bytes32 hash;
        uint256 nonce;
    }

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/
    /// @notice Tamam blocks ki list. Index 0 hamesha genesis block hota hai.
    Block[] private s_chain;

    /// @notice Mining ki mushkil: hash ke shuru mein kitne hex zeros (nibbles)
    ///         lazmi hain. Difficulty 2 ka matlab hai average ~256 koshishen.
    ///         Asal Bitcoin mein yeh target bohat zyada mushkil hota hai.
    uint256 public immutable i_difficulty;

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/
    event BlockMined(uint256 indexed index, bytes32 indexed hash, bytes32 previousHash, uint256 nonce, string data);

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/
    /// @param difficulty Hash ke shuru mein lazmi hex zeros ki tadaad.
    constructor(uint256 difficulty) {
        i_difficulty = difficulty;

        // Genesis block: chain ka pehla block. Is ka koi pichhla block nahi,
        // is liye previousHash zero rakha jata hai. Genesis ko mine nahi
        // kiya jata, sirf is ka hash calculate kar ke rakh diya jata hai.
        bytes32 genesisHash = calculateHash(0, block.timestamp, "Genesis Block", bytes32(0), 0);
        s_chain.push(
            Block({
                index: 0,
                timestamp: block.timestamp,
                data: "Genesis Block",
                previousHash: bytes32(0),
                hash: genesisHash,
                nonce: 0
            })
        );
        emit BlockMined(0, genesisHash, bytes32(0), 0, "Genesis Block");
    }

    /*//////////////////////////////////////////////////////////////
                           EXTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @notice Naya block mine kar ke chain ke aakhir mein jodta hai.
    /// @dev Mining = nonce ko 0, 1, 2, ... badal kar hash dobara calculate
    ///      karna jab tak hash difficulty ki shart (leading zeros) poori na
    ///      kar le. Yehi proof-of-work ka bunyadi khayal hai: kaam karna
    ///      mushkil, verify karna aasan.
    /// @param data Block mein rakhne wali maloomat.
    /// @return newBlockHash Mine kiye gaye block ka hash.
    function mineBlock(string calldata data) external returns (bytes32 newBlockHash) {
        if (bytes(data).length == 0) {
            revert BlockchainDemo__EmptyData();
        }

        Block memory previousBlock = s_chain[s_chain.length - 1];
        uint256 newIndex = s_chain.length;
        uint256 nonce = 0;

        // Nonce badalte raho jab tak hash target shart poori na kare.
        while (true) {
            newBlockHash = calculateHash(newIndex, block.timestamp, data, previousBlock.hash, nonce);
            if (_meetsDifficulty(newBlockHash)) {
                break;
            }
            nonce++;
        }

        s_chain.push(
            Block({
                index: newIndex,
                timestamp: block.timestamp,
                data: data,
                previousHash: previousBlock.hash,
                hash: newBlockHash,
                nonce: nonce
            })
        );

        emit BlockMined(newIndex, newBlockHash, previousBlock.hash, nonce, data);
    }

    /// @notice Poori chain ki jaanch karta hai ke koi block badla to nahi gaya.
    /// @dev Har block ke liye teen cheezein check hoti hain:
    ///      1. Block ka stored hash, us ke fields se dobara calculate kiye
    ///         gaye hash ke barabar hai (data change nahi hua).
    ///      2. Block ka previousHash asal pichhle block ke hash ke barabar
    ///         hai (chain ka link toota nahi).
    ///      3. Genesis ke ilawa har block ka hash difficulty poori karta hai
    ///         (proof-of-work asal mein kiya gaya tha).
    /// @return True agar poori chain durust hai.
    function isChainValid() external view returns (bool) {
        for (uint256 i = 0; i < s_chain.length; i++) {
            Block memory current = s_chain[i];

            bytes32 recalculated =
                calculateHash(current.index, current.timestamp, current.data, current.previousHash, current.nonce);
            if (recalculated != current.hash) {
                return false;
            }

            if (i == 0) {
                if (current.previousHash != bytes32(0)) {
                    return false;
                }
            } else {
                if (current.previousHash != s_chain[i - 1].hash) {
                    return false;
                }
                if (!_meetsDifficulty(current.hash)) {
                    return false;
                }
            }
        }
        return true;
    }

    /// @notice Kisi ek block ko verify karta hai ke us ka hash us ke data se match karta hai.
    /// @param index Block ka index.
    /// @return True agar block ka hash durust hai.
    function verifyBlock(uint256 index) external view returns (bool) {
        if (index >= s_chain.length) {
            revert BlockchainDemo__InvalidIndex(index, s_chain.length);
        }
        Block memory current = s_chain[index];
        bytes32 recalculated =
            calculateHash(current.index, current.timestamp, current.data, current.previousHash, current.nonce);
        return recalculated == current.hash;
    }

    /*//////////////////////////////////////////////////////////////
                         PUBLIC / VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @notice Block ke fields se hash calculate karta hai.
    /// @dev keccak256 Ethereum ka hash function hai. Ek hi input par hamesha
    ///      ek hi output aata hai, aur input mein zara si tabdeeli se poora
    ///      hash badal jata hai (avalanche effect).
    function calculateHash(
        uint256 index,
        uint256 timestamp,
        string memory data,
        bytes32 previousHash,
        uint256 nonce
    ) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(index, timestamp, data, previousHash, nonce));
    }

    /// @notice Chain mein kul blocks ki tadaad.
    function getBlockCount() external view returns (uint256) {
        return s_chain.length;
    }

    /// @notice Kisi index par mojood block wapas karta hai.
    function getBlock(uint256 index) external view returns (Block memory) {
        if (index >= s_chain.length) {
            revert BlockchainDemo__InvalidIndex(index, s_chain.length);
        }
        return s_chain[index];
    }

    /// @notice Chain ka sab se aakhri (latest) block.
    function getLatestBlock() external view returns (Block memory) {
        return s_chain[s_chain.length - 1];
    }

    /*//////////////////////////////////////////////////////////////
                          INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @dev Check karta hai ke hash ke pehle i_difficulty hex digits zero hain ya nahi.
    function _meetsDifficulty(bytes32 hash) internal view returns (bool) {
        // Hash ko number samajh kar dekho: jitne zyada leading zeros chahiye,
        // hash ki value utni hi chhoti honi chahiye.
        // Difficulty d ke liye hash < 2^(256 - 4*d) hona chahiye.
        if (i_difficulty == 0) {
            return true;
        }
        uint256 target = uint256(1) << (256 - (i_difficulty * 4));
        return uint256(hash) < target;
    }
}
