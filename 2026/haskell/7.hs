module Main where

import Common (readInput)

import Data.Text (Text)
import qualified Data.Text as T
import Data.Function ((&))
import Data.Functor ((<&>))
import Data.Map (Map)
import qualified Data.Map as M
import Data.List.Split (splitOn)
import Data.Maybe (fromJust)
import qualified Data.Set as S
import Math.LinearEquationSolver (Solver(Z3), solveRationalLinearEqs)
import Data.Ratio (numerator, denominator)


type Vec2i = (Int, Int)


add2i :: Vec2i -> Vec2i -> Vec2i
add2i (a1, a2) (b1, b2) = (a1 + b1, a2 + b2)


sub2i :: Vec2i -> Vec2i -> Vec2i
sub2i (a1, a2) (b1, b2) = (a1 - b1, a2 - b2)


avg2i :: Vec2i -> Vec2i -> Vec2i
avg2i (a1, a2) (b1, b2) = (div (a1 + b1) 2, div (a2 + b2) 2)


neg2i :: Vec2i -> Vec2i
neg2i (x, y) = (-x, -y)


mul2i :: Int -> Vec2i -> Vec2i
mul2i c (x, y) = (c * x, c * y)


newtype MarkerIndexPair = MarkerIndexPair (Int, Int)
    deriving (Eq, Show, Ord)

newtype Marker a = Marker a
    deriving (Eq, Show, Ord)

data Expr a = Imm Vec2i | Translated (Marker a) Vec2i | Between (Marker a) (Marker a)
    deriving (Eq, Show)

newtype MarkerEq a = MarkerEq (Marker a, Expr a)

data LinEq = LinEq
    { coefficients :: Map (Marker MarkerIndexPair) Int
    , targetLinComb :: Vec2i
    }


mapExpr :: (a -> b) -> Expr a -> Expr b
mapExpr _ (Imm v) = Imm v
mapExpr f (Translated (Marker a) v) = Translated (Marker $ f a) v
mapExpr f (Between (Marker a1) (Marker a2)) = Between (Marker $ f a1) (Marker $ f a2)


mapMarkerEq :: (a -> b) -> MarkerEq a -> MarkerEq b
mapMarkerEq f (MarkerEq (Marker a, e)) = MarkerEq (Marker $ f a, mapExpr f e)


linEq :: MarkerEq MarkerIndexPair -> LinEq
linEq (MarkerEq (m, Imm loc)) =
        LinEq { coefficients = M.singleton m 2, targetLinComb = mul2i 2 loc }
linEq (MarkerEq (m1, Translated m2 t)) =
        LinEq { coefficients = M.fromList [(m1, -2), (m2, 2)], targetLinComb = mul2i (-2) t }
linEq (MarkerEq (m1, Between m2 m3)) =
        LinEq { coefficients = M.fromList [(m1, -2), (m2, 1), (m3, 1)], targetLinComb = (0, 0) }


enumerate :: [a] -> [(Int, a)]
enumerate xs = zip [0..(length xs - 1)] xs


linEqRow :: ((Int, Int) -> Int) -> Int -> LinEq -> ([Int], Int)
linEqRow which rowLen eq = do
    let idxCoefficients = M.fromList $ coefficients eq & M.toList <&> \(Marker (MarkerIndexPair i), c) -> (which i, c)
    let row = [0..(rowLen - 1)] <&> \i -> case M.lookup i idxCoefficients of
                                                Just c -> c
                                                Nothing -> 0
    (row, which $ targetLinComb eq)


solve :: Text -> IO (Map String (Rational, Rational))
solve input = do

    let eqsWithStrings = parseExpr . T.unpack <$> T.lines input
    let markerSet = S.fromList $ concat $ markersInEq <$> eqsWithStrings
    let markerCount = length markerSet
    let markerIndexMap = fst $ foldl'
            (\(idxMap, counter) marker -> (M.insert marker (MarkerIndexPair (counter, counter + 1)) idxMap, counter + 2) )
            (M.empty :: Map (Marker String) MarkerIndexPair, 0)
            markerSet
    let eqsWithIndices = mapMarkerEq (\s -> fromJust $ M.lookup (Marker s) markerIndexMap) <$> eqsWithStrings
    let (a, b) = unzip [ linEqRow which (2 * markerCount) leq | leq <- linEq <$> eqsWithIndices, which <- [fst, snd] ]

    solution <- fromJust <$> solveRationalLinearEqs Z3 ((map . map) toRational a) (toRational <$> b)
    
    pure $ M.fromList $ S.toList markerSet <&> \m -> do
            let Marker s = m
            let MarkerIndexPair (ix, iy) = fromJust $ M.lookup m markerIndexMap
            (s, (solution !! ix, solution !! iy))

    where

        parse2i :: String -> (Int, Int)
        parse2i s = do
            let ns = splitOn "," $ filter (/= '+') s
            case ns of
                [n1, n2] -> (read n1, read n2)
                _ -> error $ "bad int tuple " ++ s

        parseExpr :: String -> MarkerEq String
        parseExpr s = do
            let ws = words s
            let expr =
                    if ws !! 2 == "at" then Imm $ parse2i $ ws !! 3
                    else if ws !! 3 == "from" then Translated (Marker $ ws !! 4) (parse2i $ ws !! 2)
                    else if ws !! 2 == "between" then Between (Marker $ ws !! 3) (Marker $ ws !! 5)
                    else error "bad input line"
            MarkerEq (Marker $ ws !! 0, expr)
        
        markersInExpr :: Expr a -> [Marker a]
        markersInExpr (Imm _) = []
        markersInExpr (Translated m _) = [m]
        markersInExpr (Between m1 m2) = [m1, m2]

        markersInEq :: MarkerEq a -> [Marker a]
        markersInEq (MarkerEq (m, e)) = m : markersInExpr e


showIntRational :: Rational -> String
showIntRational r = if denominator r == 1 then show (numerator r) else error "non int rational"


main :: IO ()
main = do
    input <- readInput 7
    solution <- solve input
    let target1 = fromJust $ M.lookup "SHOVEL" solution
    putStrLn $ (showIntRational $ fst target1) ++ "," ++ (showIntRational $ snd target1)
    let target2 = fromJust $ M.lookup "X" solution
    putStrLn $ (showIntRational $ fst target2) ++ "," ++ (showIntRational $ snd target2)