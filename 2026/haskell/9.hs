module Main where

import Common (commonMain)

import Data.Text (Text)
import qualified Data.Text as T
import Data.Function ((&))
import Data.Functor ((<&>))
import Data.Map (Map)
import qualified Data.Map as M
import Data.List (intercalate, mapAccumL, subsequences, uncons, transpose)
import Control.Arrow ((>>>))
import Data.Set (Set)
import qualified Data.Set as S
import Data.Maybe (fromJust, listToMaybe)
import Data.Array
import Data.Foldable (asum)
import Control.Applicative ((<|>))


add2 :: (Int, Int) -> (Int, Int) -> (Int, Int)
add2 (a1, a2) (b1, b2) = (a1 + b1, a2 + b2)


sub2 :: (Int, Int) -> (Int, Int) -> (Int, Int)
sub2 (a1, a2) (b1, b2) = (a1 - b1, a2 - b2)


data Trace = Unknown | Blocked | Vertical | Horizontal | RightUp | UpLeft | LeftDown | DownRight
    deriving (Eq, Show)


charForTrace :: Trace -> Char
charForTrace trace = case trace of
    Unknown -> '.'
    Blocked -> '#'
    Vertical -> '|'
    Horizontal -> '-'
    RightUp -> 'L'
    UpLeft -> 'J'
    LeftDown -> '7'
    DownRight -> 'F'


data Mainboard = Mainboard (Array (Int, Int) Trace)


instance Show Mainboard where
    show (Mainboard (a)) = do
        let (lowBound, highBound) = bounds a
        intercalate "\n" $ [(snd lowBound)..(snd highBound)] <&>
                \y -> [(fst lowBound)..(fst highBound)] <&>
                    \x -> charForTrace $ a ! (x, y)


(!!!) :: Mainboard -> (Int, Int) -> Trace
Mainboard (a) !!! i = if inRange (bounds a) i then a ! i else Blocked


boardBounds :: Mainboard -> ((Int, Int), (Int, Int))
boardBounds (Mainboard (a)) = bounds a


neighbors :: (Int, Int) -> Mainboard -> [((Int, Int), Trace)]
neighbors i m = [(1, 0), (0, -1), (-1, 0), (0, 1)] <&> add2 i <&> \j -> (j, m !!! j)


neighborhood ::  (Int, Int) -> Mainboard -> (Trace, Trace, Trace, Trace, Trace)
neighborhood i m = (
        m !!! i,
        m !!! (add2 i (1, 0)),
        m !!! (add2 i (0, -1)),
        m !!! (add2 i (-1, 0)),
        m !!! (add2 i (0, 1))
    )


data Direction = DirRight | DirUp | DirLeft | DirDown
    deriving (Eq, Show)


traceFromDirections :: Direction -> Direction -> Trace
traceFromDirections DirRight DirUp = RightUp
traceFromDirections DirRight DirLeft = Horizontal
traceFromDirections DirRight DirDown = DownRight
traceFromDirections DirUp DirLeft = UpLeft
traceFromDirections DirUp DirDown = Vertical
traceFromDirections DirLeft DirDown = LeftDown
traceFromDirections a b
    | a == b = error "bad"
    | otherwise = traceFromDirections b a


pairwiseCombinations :: [a] -> [(a, a)]
pairwiseCombinations xs = (filter (\s -> length s == 2) $ subsequences xs)
        <&> \p -> (p !! 0, p !! 1)


possibleTraces :: (Int, Int) -> Mainboard -> [Trace]
possibleTraces i m = do
    let (this, right, up, left, down) = neighborhood i m
    let mustConnectRight = elem right [Horizontal, UpLeft, LeftDown]
    let mustConnectUp = elem up [Vertical, LeftDown, DownRight]
    let mustConnectLeft = elem left [Horizontal, RightUp, DownRight]
    let mustConnectDown = elem down [Vertical, RightUp, UpLeft]
    let mustConnect =
            (if mustConnectRight then [DirRight] else [])
            ++ (if mustConnectUp then [DirUp] else [])
            ++ (if mustConnectLeft then [DirLeft] else [])
            ++ (if mustConnectDown then [DirDown] else [])
    let canConnectRight = mustConnectRight || right == Unknown
    let canConnectUp = mustConnectUp || up == Unknown
    let canConnectLeft = mustConnectLeft || left == Unknown
    let canConnectDown = mustConnectDown || down == Unknown
    let canConnect =
            (
                (if canConnectRight then [DirRight] else [])
                ++ (if canConnectUp then [DirUp] else [])
                ++ (if canConnectLeft then [DirLeft] else [])
                ++ (if canConnectDown then [DirDown] else [])
            ) & (filter $ \d -> not $ elem d mustConnect)
    if this /= Unknown then [this]
    else if length mustConnect == 2 then
        [traceFromDirections (mustConnect !! 0) (mustConnect !! 1)]
    else if length mustConnect == 1 then
        traceFromDirections (mustConnect !! 0) <$> canConnect
    else if length mustConnect == 0 then
        (\(a, b) -> traceFromDirections a b) <$> pairwiseCombinations canConnect
    else []


solveTrace :: (Int, Int) -> Mainboard -> Trace
solveTrace i m = do
    let possible = possibleTraces i m
    if length possible == 1 then possible !! 0
    else m !!! i


traceFromChar :: Char -> Trace
traceFromChar c = case c of
    '.' -> Unknown
    '#' -> Blocked
    '|' -> Vertical
    '-' -> Horizontal
    'L' -> RightUp
    'J' -> UpLeft
    '7' -> LeftDown
    'F' -> DownRight
    _ -> error $ "bad character " ++ [c]


parse :: Text -> Mainboard
parse text = do
    let textLines = T.lines text
    Mainboard $ listArray
        ((0, 0), sub2 (T.length $ textLines !! 0, length textLines) (1, 1))
            $ concat $ transpose $ textLines <&> (T.unpack >>> fmap traceFromChar)


printTime :: Mainboard -> Int
printTime m = sum $ range (boardBounds m) <&> \(x, y) -> (1 + y + 1000 * x) * baseTime (m !!! (x, y))
        where baseTime t = case t of
                Unknown -> 0
                Blocked -> 0
                Vertical -> 2
                Horizontal -> 3
                DownRight -> 5
                LeftDown -> 7
                RightUp -> 11
                UpLeft -> 13


part1 :: Text -> Mainboard
part1 input = do
    let inputBoard = parse input
    let (solvedBoard, _) = until
            (\(_, c) -> c)
            step
            (inputBoard, False)
    solvedBoard
    where
        step :: (Mainboard, Bool) -> (Mainboard, Bool)
        step (mIn, _) = do
            let (anyChanged, mOut) = mapAccumL
                    (\c i -> let t = solveTrace i mIn in (c || t /= mIn !!! i, (i, t)))
                    False
                    (range $ boardBounds mIn)
            (Mainboard $ array (boardBounds mIn) mOut, not anyChanged)


getUnknownTraceBlob :: (Int, Int) -> Mainboard -> Set (Int, Int)
getUnknownTraceBlob startIndex mainboard = step startIndex (S.singleton startIndex) & S.union (S.singleton startIndex)
    where
        step :: (Int, Int) -> Set (Int, Int) -> Set (Int, Int)
        step i seen = do
            let newNeighbors = map fst $ filter (\(j, t) -> t == Unknown && not (elem j seen)) $ neighbors i mainboard
            let newSeen = S.union seen $ S.fromList newNeighbors
            foldl' (\s j -> S.union s $ step j newSeen) S.empty newNeighbors


setTrace :: (Int, Int) -> Trace -> Mainboard -> Mainboard
setTrace i t (Mainboard (a)) = Mainboard $ a // [(i, t)]


traceDirections :: Trace -> [Direction]
traceDirections t = case t of
    Vertical -> [DirUp, DirDown]
    Horizontal -> [DirRight, DirLeft]
    RightUp -> [DirRight, DirUp]
    UpLeft -> [DirUp, DirLeft]
    LeftDown -> [DirLeft, DirDown]
    DownRight -> [DirDown, DirRight]
    _ -> []


directionDelta :: Direction -> (Int, Int)
directionDelta d = case d of
    DirRight -> (1, 0)
    DirUp -> (0, -1)
    DirLeft -> (-1, 0)
    DirDown -> (0, 1)


pathNeighbors :: (Int, Int) -> Mainboard -> [((Int, Int), Trace)]
pathNeighbors i m = traceDirections (m !!! i) <&> directionDelta <&> add2 i <&> \j -> (j, m !!! j)


type PathJumpTable = Map (Int, Int) ((Int, Int), (Int, Int))


findEndpoint :: (Int, Int) -> Mainboard -> ((Int, Int), (Int, Int))
findEndpoint start mainboard = iter start (-1, -1)
    where
        iter :: (Int, Int) -> (Int, Int) -> ((Int, Int), (Int, Int))
        iter cur prev = do
            case listToMaybe [ i | (i, t) <- pathNeighbors cur mainboard, i /= prev && t /= Unknown ] of
                Just next -> iter next cur
                Nothing -> (cur, prev)


createJumpTable :: Mainboard -> PathJumpTable
createJumpTable m = do
    M.fromList [ (i, findEndpoint i m) | i <- range(boardBounds m), hasUnknownNeighbor i ]
            where hasUnknownNeighbor i = (length $ filter ((== Unknown) . snd) $ pathNeighbors i m) /= 0


isClosedLoop :: (Int, Int) -> PathJumpTable -> Mainboard -> Bool
isClosedLoop start jumpTable mainboard = iter start (S.singleton start)
    where
        iter :: (Int, Int) -> Set (Int, Int) -> Bool
        iter cur visited = do
            let maybeNext = do
                    case M.lookup cur jumpTable of
                        Just (jumpTo, jumpPrev) | not $ S.member jumpTo visited ->
                            Just (jumpTo, S.insert jumpPrev visited)
                        _ -> fmap (\i -> (i, visited)) $ listToMaybe $ fmap fst $ filter (\(i, _) -> not $ S.member i visited)
                                    $ pathNeighbors cur mainboard
            case maybeNext of
                Just (next, updatedVisited) ->
                    if mainboard !!! next == Unknown then False
                    else iter next (S.insert next updatedVisited)
                Nothing -> True


fillIndices :: (Int, Int) -> Set (Int, Int) -> PathJumpTable -> Mainboard -> Maybe Mainboard
fillIndices solveIndex moreIndices jumpTable mainboard = do
    asum $ possibleTraces solveIndex mainboard <&> \t -> do
        let possibleBoard = setTrace solveIndex t mainboard
        let maybeNextIndex = (
                    listToMaybe $ fmap fst $ filter ((== Unknown) . snd) $ pathNeighbors solveIndex mainboard
                ) <|> S.lookupMin moreIndices
        case maybeNextIndex of
            Just nextIndex ->
                if isClosedLoop solveIndex jumpTable possibleBoard then Nothing
                else fillIndices nextIndex (S.delete nextIndex moreIndices) jumpTable possibleBoard
            Nothing ->
                if isClosedLoop solveIndex jumpTable possibleBoard then Just possibleBoard
                else Nothing


part2 :: Text -> Mainboard
part2 input = do
    let mainboard = part1 input
    let unknownIndices = filter (\i -> mainboard !!! i == Unknown) $ range (boardBounds mainboard)
    let (solveIndex, moreIndices) = fromJust $ uncons unknownIndices
    let jumpTable = createJumpTable mainboard
    fromJust $ fillIndices solveIndex (S.fromList moreIndices) jumpTable mainboard


main :: IO ()
main = commonMain 9 (printTime . part1) (printTime . part2)