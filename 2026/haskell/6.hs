module Main where

import Common (commonMain)

import Data.Text (Text)
import qualified Data.Text as T
import Data.Function ((&), on)
import Data.Functor ((<&>))
import Data.Map (Map)
import qualified Data.Map as M
import Data.List (find, unfoldr, maximumBy)
import Data.List.Split (splitOneOf)
import Control.Arrow ((>>>))
import Data.Set (Set)
import qualified Data.Set as S
import Data.Maybe (fromJust)
import Data.Array (Array)
import qualified Data.Array as A


data Node = Node Int
    deriving (Eq, Ord)


instance Show Node where
    show (Node i) = show i


data Graph = Graph (Map Node [Node])
    deriving (Show)


empty :: Graph
empty = Graph $ M.empty


nodes :: Graph -> [Node]
nodes (Graph m) = M.keys m


neighbors :: Node -> Graph -> [Node]
neighbors u (Graph m) = case M.lookup u m of
    Just vs -> vs
    Nothing -> []


neighborsSet :: Node -> Graph -> Set Node
neighborsSet u g = S.fromList $ neighbors u g


commonNeighbors :: Node -> Node -> Graph -> [Node]
commonNeighbors n1 n2 g = S.toList $ S.intersection (neighborsSet n1 g) (neighborsSet n2 g)


commonNeighborsSet :: Node -> Node -> Graph -> Set Node
commonNeighborsSet n1 n2 g = S.fromList $ commonNeighbors n1 n2 g


insertEdge :: Node -> Node -> Graph -> Graph
insertEdge u v (Graph m) = Graph
    $ M.insertWith (++) u [v] m
    & M.insertWith (++) v [u]


distanceMap :: Node -> Graph -> Map Node Int
distanceMap u g = distanceMapIter (S.singleton u) (S.singleton u) g
    where
        distanceMapIter :: Set Node -> Set Node -> Graph -> Map Node Int
        distanceMapIter explored leaves graph = do
            let  zeroDistMap = foldl' (\m l -> M.insert l 0 m) M.empty leaves
            let newLeaves = S.difference
                    (S.fromList $ concat $ S.toList leaves <&> flip neighbors graph)
                    explored
            if length newLeaves > 0 then do
                let newExplored = S.union explored newLeaves
                M.union zeroDistMap $ M.map (+1) $ distanceMapIter newExplored newLeaves graph
            else zeroDistMap


parse :: Text -> Graph
parse input = do
    foldl' (\g f -> f g) (empty :: Graph) $
        concat $ (flip fmap) (T.lines input) $ T.unpack >>> splitOneOf "-," >>> parseLine
    where
        parseLine (u : vs) = (
                    vs <&> \v -> insertEdge (Node $ read u) (Node $ read v)
                )
        parseLine _ = error "bad line"


isCorner :: Node -> Graph -> Bool
isCorner n g = length (neighbors n g) == 2


isEdge :: Node -> Graph -> Bool
isEdge n g = length (neighbors n g) == 3


windows :: Int -> [a] -> [[a]]
windows windowLength xs = do
    let w = take windowLength xs
    if length w == windowLength then w : windows windowLength (drop 1 xs)
    else []


windows2 :: [a] -> [(a, a)]
windows2 xs = windows 2 xs <&> \w -> (w !! 0, w !! 1)


buildDiagonal :: Set Node -> [Node] -> Graph -> [Node]
buildDiagonal _ [firstDiag] graph = neighbors firstDiag graph
buildDiagonal built prevDiag graph = do
    let firstDiag = nextEdgeNode $ prevDiag !! 0
    let middleDiag = windows2 prevDiag <&> \(n1, n2) ->
            fromJust $ S.lookupMin $ S.difference (commonNeighborsSet n1 n2 graph) built
    let lastDiag = nextEdgeNode $ last prevDiag
    (if middleDiag !! 0 /= firstDiag then [firstDiag] else [])
        ++ middleDiag
        ++ (if last middleDiag /= lastDiag then [lastDiag] else [])
    where
        nextEdgeNode :: Node -> Node
        nextEdgeNode fromNode = fromJust $ find
            (\n -> not (S.member n built) && (isCorner n graph || isEdge n graph))
            (neighbors fromNode graph)


enumerate :: [a] -> [(Int, a)]
enumerate xs = zip [0..(length xs - 1)] xs


indexMaximumBy :: Ord b => (a -> b) -> [a] -> Int
indexMaximumBy f xs = fst $ maximumBy (compare `on` f . snd) (enumerate xs)


buildGrid :: Graph -> Array (Int, Int) Node
buildGrid graph = do
    let corner = fromJust $ find (flip isCorner graph) (nodes graph)
    let diagonals = [[corner]] ++ unfoldr
            (
                \(built, prevDiag) ->
                    if length prevDiag == 1 && prevDiag !! 0 /= corner then Nothing
                    else do
                        let diag = buildDiagonal built prevDiag graph
                        Just (diag, (S.union built (S.fromList diag), diag))
            )
            (S.singleton corner, [corner])
    let longestDiagIdx = indexMaximumBy length diagonals
    let width = length diagonals - longestDiagIdx
    let height = longestDiagIdx + 1
    A.array
        ((0, 0), (width - 1, height - 1))
        [
            ((
                if i <= longestDiagIdx then j else i - longestDiagIdx + j,
                if i <= longestDiagIdx then height - 1 - i + j else j),
                node
            )
                | (i, diag) <- enumerate diagonals, (j, node) <- enumerate diag
            ]


add2 :: (Int, Int) -> (Int, Int) -> (Int, Int)
add2 (a1, a2) (b1, b2) = (a1 + b1, a2 + b2)


sub2 :: (Int, Int) -> (Int, Int) -> (Int, Int)
sub2 (a1, a2) (b1, b2) = (a1 - b1, a2 - b2)


neg2 :: (Int, Int) -> (Int, Int)
neg2 (a1, a2) = (-a1, -a2)


part1 :: Text -> Node
part1 input = do
    let graph :: Graph = parse input
    let cornerNodes = filter (flip isCorner graph) (nodes graph)
    let distanceMaps = flip distanceMap graph <$> cornerNodes
    fromJust $ find (\n -> length (S.fromList $ distanceMaps <&> M.lookup n) == 1) (nodes graph)


part2 :: Text -> (Int, Int)
part2 input = do
    let graph = parse input
    let grid = buildGrid graph
    let target1 = (47, 30)
    let translateNodes = neg2 $ nodePos 1 grid
    let translateTargets = neg2 target1
    let node2 = add2 (nodePos 2 grid) translateNodes
    let target2 = add2 (29, 59) translateTargets
    let node3 = add2 (nodePos 3 grid) translateNodes
    let target3 = add2 (56, 35) translateTargets
    let node2026 = add2 (nodePos 2026 grid) translateNodes
    let transforms = [
            (iterate rotateTrans >>> (!! rotateTimes)) . flipTrans
            | flipTrans <- [id, flipTrans1, flipTrans2], rotateTimes <- [0..3]
            ]
    let targetTransform = find (\t -> t node2 == target2 && t node3 == target3) transforms
    add2 (neg2 translateTargets) $ fromJust $ ($ node2026) <$> targetTransform
    where
        nodePos i grid = fst $ fromJust $ find (\(_, (Node n)) -> n == i) (A.assocs grid)
        flipTrans1 (x, y) = (-x, y)
        flipTrans2 (x, y) = (-x, y)
        rotateTrans (x, y) = (-y, x)


main :: IO ()
main = commonMain 6 part1 part2