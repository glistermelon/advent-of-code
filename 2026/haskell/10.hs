module Main where

import Common (commonMain)

import Data.Text (Text)
import qualified Data.Text as T
import Data.Functor ((<&>))
import Data.Map (Map)
import qualified Data.Map as M
import Data.List (transpose)
import Control.Arrow ((>>>))
import Data.Set (Set)
import qualified Data.Set as S
import Data.Maybe (fromJust, listToMaybe, mapMaybe)
import Data.Array
import Data.Graph.Inductive (NodeMap, spLength)
import Data.Graph.Inductive.Graph (labNodes)
import Data.Graph.Inductive.PatriciaTree (Gr)
import Data.Graph.Inductive.NodeMap (mkMapGraph)
import Data.PQueue.Prio.Min (MinPQueue, minView, insert, singleton)


add2 :: (Int, Int) -> (Int, Int) -> (Int, Int)
add2 (a1, a2) (b1, b2) = (a1 + b1, a2 + b2)


sub2 :: (Int, Int) -> (Int, Int) -> (Int, Int)
sub2 (a1, a2) (b1, b2) = (a1 - b1, a2 - b2)


neg2 :: (Int, Int) -> (Int, Int)
neg2 (a1, a2) = (-a1, -a2)


data Tile = Crystal | RobotStart | Shelter | Open
    deriving (Eq, Show)


type Region = (Array (Int, Int) Tile)


walkable :: Tile -> Bool
walkable t = case t of
    Crystal -> False
    RobotStart -> True
    Shelter -> True
    Open -> True


tileFromChar :: Char -> Tile
tileFromChar c = case c of
    '#' -> Crystal
    '@' -> RobotStart
    'S' -> Shelter
    '.' -> Open
    _ -> error $ "bad character " ++ [c]


parse :: Text -> Region
parse text = do
    let textLines = T.lines text
    listArray
        ((1, 1), (T.length $ textLines !! 0, length textLines))
            $ concat $ transpose $ textLines <&> (T.unpack >>> fmap tileFromChar)


enumerate :: [a] -> [(Int, a)]
enumerate xs = zip [0..(length xs - 1)] xs


makeRegionGraph :: Region -> Gr (Int, Int) Int
makeRegionGraph region = do
    let nodes :: [(Int, Int)] = range $ bounds region
    let edges = [
                (i, add2 i d, 1)
                | i <- range (bounds region),
                  d <- [(1, 0), (-1, 0), (0, 1), (0, -1)],
                  walkable (region ! i) && walkable (region ! (add2 i d))
            ]
    let (graph, _) :: (Gr (Int, Int) Int, NodeMap (Int, Int)) = mkMapGraph nodes edges
    graph


bfs :: (Eq a, Ord a, Show a) => [(a, [b])] -> Set a -> a -> (a -> [(a, b)]) -> Maybe [b]
bfs [] _ _ _ = Nothing
bfs ((cur, path) : queue) visited goal exploreFn = do
    let new = filter (not . (`S.member` visited) . fst) $ exploreFn cur
    let found = listToMaybe $ filter ((== goal) . fst) new
    case found of
        Just (_, foundPath) -> Just $ [foundPath] ++ path
        Nothing -> do
            let updatedQueue = queue ++ fmap (\(next, pathPart) -> (next, [pathPart] ++ path)) new
            let updatedVisited = S.union visited $ S.fromList $ fst <$> new
            bfs updatedQueue updatedVisited goal exploreFn


walk :: Region -> (Int, Int) -> (Int, Int) -> (Int, Int)
walk r d i = let j = add2 i d in if walkable $ r ! j then j else i


astar :: (Eq a, Ord a, Show a) => MinPQueue Int a -> Map a Int -> a -> (a -> [(a, Int)]) -> (a -> Int) -> Maybe Int
astar queue0 costs0 goal explorer heuristic = case minView queue0 of
    Nothing -> Nothing
    Just (cur, queue1)
        | cur == goal -> Just $ fromJust $ M.lookup goal costs0
        | otherwise -> do
            let (queue2, costs1) = foldl'
                    (
                        \(queue', costs') (next, deltaCost) -> do
                            -- let (next, deltaCost) = traceShowId (next', deltaCost')
                            let curNextCost = M.lookup next costs'
                                newNextCost = fromJust (M.lookup cur costs') + deltaCost
                            if curNextCost == Nothing || newNextCost < fromJust curNextCost then
                                (
                                    insert (newNextCost + heuristic next) next queue',
                                    M.insert next newNextCost costs'
                                )
                            else
                                (queue', costs')
                    )
                    (queue1, costs0)
                    (explorer cur)
            astar queue2 costs1 goal explorer heuristic


makeDistanceMap :: Region -> (Int, Int) -> Map (Int, Int) Int
makeDistanceMap region origin = internal 0 [origin] S.empty
    where
        internal :: Int -> [(Int, Int)] -> Set (Int, Int) -> Map (Int, Int) Int
        internal _ [] _ = M.empty
        internal distance current visited =
            M.union (M.fromList [ (i, distance) | i <- current ]) $
                internal
                        (distance + 1)
                        [ j | i <- current, d <- [(1, 0), (-1, 0), (0, 1), (0, -1)], let j = add2 i d, not $ S.member j visited, walkable $ region ! j ]
                        (S.union visited $ S.fromList current)


part1 :: Text -> Int
part1 input = do
    product $ solve <$> parse <$> T.splitOn "\n\n" input
    where
    solve :: Region -> Int
    solve region = do
        let graph = makeRegionGraph region
        sum [
                fromJust $ listToMaybe $ mapMaybe (\(n, _) -> spLength startNode n graph) $ filter (\(_, i) -> region ! i == Shelter) $ labNodes graph
                | startNode <- fmap fst $ filter (\(_, i) -> region ! i == RobotStart) $ labNodes graph
            ]


part2 :: Text -> Int
part2 input = do 

    product $ fmap fromJust $ parse <$> T.splitOn "\n\n" input <&> \region -> do
        let starts = filter (\i -> region ! i == RobotStart) $ range (bounds region)
        let goals = filter (\i -> region ! i == Shelter) $ range (bounds region)
        let distanceMaps = makeDistanceMap region <$> goals
        astar
            (singleton 0 starts)
            (M.singleton starts 0)
            goals
            (explore region Nothing goals)
            (\positions -> maximum $ fmap (\(p, m) -> fromJust $ M.lookup p m) $ zip positions distanceMaps)

    where

    explore :: Region -> Maybe [(Int, Int)] -> [(Int, Int)] -> [(Int, Int)] -> [([(Int, Int)], Int)]
    explore region prevPositions goal positions = do
        let branches = [
                newPositions
                | d <- [(1, 0), (-1, 0), (0, 1), (0, -1)],
                let newPositions = walk region d <$> positions,
                prevPositions /= Just newPositions && newPositions /= positions
                ]
        -- let branches = traceShow (replicate depth ' ', positions, branches', length branches') branches'
        if length branches == 1 || prevPositions == Nothing then do
            let found = [ (b2, c + 1) | b1 <- branches, (b2, c) <- explore region (Just positions) goal b1 ]
            if any (== goal) branches && all ((/= goal) . fst) found then
                (goal, 1) : found
            else
                found
        else
            [ (b, 1) | b <- branches ]


main :: IO ()
main = commonMain 10 part1 part2